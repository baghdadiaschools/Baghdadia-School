"""Non-printing safety check for tracked source, history and distribution bundles."""
from pathlib import Path
import re
import subprocess
import sys
import zipfile

def git(*args):
    return subprocess.check_output(["git", *args])

sensitive = re.compile(r"(^|/)(\.env(?!\.example$)(\..+)?|key\.properties|\.pg[^/]*|[^/]+\.(pem|key|keystore|p12|jks|p8|log|dump|backup|sql.gz|mobileprovision|bak))($|/)", re.I)
patterns = [
    rb"-----BEGIN (?:RSA |EC |OPENSSH |ENCRYPTED )?PRIVATE KEY-----\s*[A-Za-z0-9+/]{24,}",
    rb"(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{50,}|AKIA[A-Z0-9]{16}|AIza[\w-]{35}|sk-(?:proj-)?[A-Za-z0-9_-]{40,})",
    rb"postgres(?:ql)?://[^/\s:'" + b'"' + rb"]+:[^\s@'" + b'"' + rb"]{12,}@",
    rb"(?:PEPPER|ORIGIN_SECRET|INITIAL_ADMIN_CODE|storePassword|keyPassword)\s*=\s*[A-Za-z0-9_-]{24,}",
]
findings = set()
count = 0
def scan(name, data, bundle=False):
    global count
    count += 1
    if sensitive.search(name):
        findings.add((name, "sensitive filename"))
    for index, pattern in enumerate(patterns):
        if re.search(pattern, data):
            findings.add((name, "credential pattern %d" % index))
    if bundle and re.search(rb"(?:GUEST_CODE_HASH|DATABASE_URL|INITIAL_ADMIN_CODE|ORIGIN_SECRET|[0-9a-f]{64}:[0-9a-f]{128})", data):
        findings.add((name, "privileged server configuration"))

for raw in git("ls-files", "-z").split(b"\0"):
    if raw:
        path = Path(raw.decode())
        if path.is_file():
            scan(path.as_posix(), path.read_bytes())
if "--history" in sys.argv:
    items = [(x.split(" ",1)) for x in git("rev-list","--objects","--all").decode().splitlines() if " " in x]
    with subprocess.Popen(["git","cat-file","--batch"], stdin=subprocess.PIPE,stdout=subprocess.PIPE) as proc:
        for sha,name in items:
            proc.stdin.write((sha+"\n").encode())
            proc.stdin.flush()
            _,kind,size = proc.stdout.readline().split()
            data=proc.stdout.read(int(size))
            proc.stdout.read(1)
            if kind==b"blob":
                scan("history/"+name,data)
        proc.stdin.close()
        if proc.wait():
            raise RuntimeError("History scan failed")
for arg in sys.argv[1:]:
    if arg.startswith("--"):
        continue
    p = Path(arg)
    if p.is_dir():
        for f in p.rglob("*"):
            if f.is_file():
                scan(f.as_posix(), f.read_bytes(),True)
    else:
        with zipfile.ZipFile(p) as z:
            for f in z.namelist():
                scan(p.name+"/"+f,z.read(f),True)
print(count,"files or objects checked,",len(findings),"findings")
for path,reason in sorted(findings):
    print(path,reason)
sys.exit(bool(findings))
