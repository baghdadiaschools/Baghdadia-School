import EmbeddedPostgres from "embedded-postgres";
import assert from "node:assert/strict";
import { URI } from "otpauth";
for (const key of [
  "RUNTIME_DATABASE_URL",
  "USE_RUNTIME_ROLE",
  "DB_TLS",
  "RENDER",
  "PUBLIC_ORIGIN",
  "ORIGIN_SECRET",
  "READ_ONLY",
  "USER_UPLOAD_MIB_PER_DAY",
  "USER_REQUESTS_PER_DAY",
])
  delete process.env[key];
import { createHmac, randomBytes, scryptSync } from "node:crypto";
import QR from "qrcode";
import jsQR from "jsqr";
import { PNG } from "pngjs";
import { execFileSync, spawn } from "node:child_process";
import { readFileSync, rmSync } from "node:fs";
const ctl = (...args) =>
  execFileSync(
    "node_modules/@embedded-postgres/windows-x64/native/bin/pg_ctl.exe",
    ["-D", ".pgtest" + process.pid, ...args],
    { stdio: "ignore" },
  );
const windows = process.platform === "win32";
const secret = () => randomBytes(32).toString("hex");
const password = secret(),
  port = 25336;
const pg = new EmbeddedPostgres({
  databaseDir: ".pgtest" + process.pid,
  port,
  password,
  user: "postgres",
  persistent: false,
  postgresFlags: ["-h", "127.0.0.1"],
  initdbFlags: ["--encoding=UTF8"],
  onLog: () => {},
});
process.env.DATABASE_URL =
  "postgres://postgres:" + password + "@127.0.0.1:" + port + "/postgres";
process.env.PEPPER = secret();
const previewCode = secret(),
  salt = secret();
process.env.GUEST_CODE_HASH =
  salt +
  ":" +
  scryptSync(previewCode, salt, 64, {
    N: 32768,
    r: 8,
    p: 3,
    maxmem: 67108864,
  }).toString("hex");
const { app, pool, migrate, bootstrap, template } = await import("./main.mjs");
await pg.initialise();
if (windows)
  ctl(
    "start",
    "-l",
    ".pgtest" + process.pid + "/db.log",
    "-o",
    "-p " + port + " -h 127.0.0.1",
  );
else await pg.start();
const server = app.listen(0, "127.0.0.1");
try {
  if (!process.argv.includes("--web")) {
    // Exercise an in-place upgrade with an already signed-in user.
    const device = secret(),
      token = secret();
    const digest = (value) =>
      createHmac("sha256", process.env.PEPPER).update(value).digest("hex");
    await pool.query(readFileSync("001.sql", "utf8"));
    await pool.query(`create table migrations(version int primary key);
      insert into migrations values(1);
      insert into accounts(id,name,school_id,role) values(-1,'Existing','old','admin')`);
    await pool.query("insert into devices(uid,proof) values(-1,$1)", [
      digest("device" + device),
    ]);
    await pool.query("insert into sessions(uid,token) values(-1,$1)", [
      digest("session" + token),
    ]);
    await migrate();
    assert.equal((await client(device, token)("state")).me.id, -1);
    await pool.query(
      "delete from usage_daily where uid=-1;delete from devices where uid=-1;delete from accounts where id=-1",
    );
    console.log("PASS version 1 upgrade preserves signed-in devices");
  }
  await migrate();
  await migrate();
  await pool.query(readFileSync("runtime-role.sql", "utf8"));
  process.env.USE_RUNTIME_ROLE = "1";
  const local = "http://127.0.0.1:" + server.address().port;
  const headers = { "content-type": "application/json" };
  const request = (data, extra = {}) =>
    fetch(local + "/api/login", {
      method: "POST",
      headers: { ...headers, ...extra },
      body: JSON.stringify(data),
    });
  assert.equal(
    (await request({}, { origin: "https://invalid.example" })).status,
    403,
  );
  assert.equal(
    (await request({}, { "content-type": "text/plain" })).status,
    415,
  );
  const big = await request({ junk: "a".repeat(4200) });
  assert.equal(big.status, 413);
  assert.equal(big.headers.get("cache-control"), "no-store");
  assert.equal(big.headers.get("x-frame-options"), "DENY");
  assert.match(
    big.headers.get("content-security-policy"),
    /frame-ancestors 'none'/,
  );
  assert.match(big.headers.get("permissions-policy"), /camera=\(self\)/);
  console.log("PASS request boundaries and headers");
  function client(device = secret(), session = "") {
    const call = async (action, body = {}, error, view) => {
      const r = await fetch(
        "http://127.0.0.1:" + server.address().port + "/api/" + action,
        {
          method: "POST",
          headers: {
            "content-type": "application/json",
            "X-Device": device,
            Authorization: session,
            ...(view ? { "X-Preview-Role": view } : {}),
          },
          body: JSON.stringify(body),
        },
      );
      const out = await r.json();
      assert.equal(out.error, error, action + " returned " + out.error);
      if (out.session) session = out.session;
      return out;
    };
    return call;
  }
  const a = client(),
    t = client(),
    s = client(),
    s2 = client(),
    x = client();
  let adminCode;
  if (process.argv.includes("--web")) {
    const { prepareWebsite } = await import("./host.mjs");
    const initial = secret();
    adminCode = initial;
    process.env.INITIAL_ADMIN_CODE = initial;
    await prepareWebsite();
    assert.equal(process.env.INITIAL_ADMIN_CODE, undefined);
    const url = "http://127.0.0.1:" + server.address().port;
    assert.equal((await (await fetch(url + "/healthz")).json()).ready, true);
    const page = await (await fetch(url)).text();
    assert.ok(page.includes("flutter_bootstrap.js") && !page.includes(initial));
    assert.ok(
      page.includes('rel="apple-touch-icon"') &&
        page.includes('rel="manifest"'),
    );
    const manifest = await (await fetch(url + "/manifest.webmanifest")).json();
    assert.equal(manifest.display, "standalone");
    assert.equal(manifest.start_url, "/");
    for (const icon of [
      ...manifest.icons,
      { src: "apple-touch-icon.png", sizes: "180x180" },
    ]) {
      const image = await fetch(url + "/" + icon.src);
      const { width, height } = PNG.sync.read(
        Buffer.from(await image.arrayBuffer()),
      );
      assert.equal(`${width}x${height}`, icon.sizes);
    }
    for (const path of [
      "/main.dart.js",
      "/assets/assets/intro.mp4",
      "/sounds.js",
      "/guest.js",
      "/qr.js",
      "/qr-reader.js",
      "/qr-reader-license.txt",
    ])
      assert.equal((await fetch(url + path, { method: "HEAD" })).status, 200);
    for (const path of ["/.env", "/server/main.mjs", "/001.sql"])
      assert.equal((await fetch(url + path)).status, 404);
    await a("login", { code: initial });
    if (process.argv.includes("--qr-ui")) {
      const { verifyCamera } = await import("./qr-browser-test.mjs");
      await verifyCamera(app, url, a, pool);
    }
    await pool.query("update accounts set name='Principal' where id=1");
    console.log(
      "PASS release website, DB health, private file isolation and initial admin login",
    );
  } else {
    adminCode = await bootstrap("Principal", "001");
    await a("login", { code: adminCode });
  }
  await a("disable", { id: 1 }, "last");
  const demo = client(),
    anotherDemo = client();
  const ticket = await demo("login", { code: previewCode });
  assert.equal(ticket.guest, true);
  await a("state", {}, "forbidden", "admin");
  await demo("state", {}, "forbidden");
  await demo("state", {}, "forbidden", "unknown");
  await client(secret(), ticket.session)("state", {}, "session", "admin");
  for (const view of ["student", "teacher", "admin"]) {
    const state = await demo("state", {}, undefined, view);
    assert.equal(state.me.role, view);
    assert.match(state.me.school_id, /^DEMO-/);
    if (view === "student") {
      assert.equal(state.lessons.length, 7);
      assert.equal(state.grades.length, 1);
      assert.equal(
        (await demo("thread", { peer: 2 }, undefined, view)).messages.length,
        2,
      );
    }
    if (view === "admin") {
      assert.equal(state.accounts.length, 3);
      assert.ok(state.accounts.every((a) => a.school_id.startsWith("DEMO-")));
    }
    for (const action of [
      "account",
      "reissue",
      "reset",
      "delete",
      "grade",
      "attendance",
      "post",
      "send",
      "file",
      "publish",
      "read",
      "catalog",
    ])
      await demo(action, { id: 1 }, "guestReadOnly", view);
  }
  await demo("prefs", { prefs: { lang: "en" } }, undefined, "student");
  assert.equal(
    (await demo("state", {}, undefined, "teacher")).me.prefs.lang,
    "en",
  );
  await anotherDemo("login", { code: previewCode });
  assert.deepEqual(
    (await anotherDemo("state", {}, undefined, "teacher")).me.prefs,
    {},
  );
  await demo("logout", {}, undefined, "admin");
  await demo("state", {}, "session", "student");
  await pool.query("update school_preview.guest_sessions set expires=now()");
  await anotherDemo("state", {}, "session", "admin");
  assert.equal((await a("state")).accounts.length, 1);
  assert.equal((await a("state")).me.name, "Principal");
  console.log(
    "PASS guest role views, data isolation, read-only access, preferences, logout and expiry",
  );
  const add = async (kind, name, props = {}) =>
    (await a("catalog", { kind, name, ...props })).id;
  const year_id = await add("years", "2026"),
    class_id = await add("classes", "Six"),
    subject_id = await add("subjects", "Math"),
    term_id = await add("terms", "Term", { year_id }),
    section_id = await add("sections", "A", { class_id, year_id }),
    other = await add("sections", "B", { class_id, year_id });
  const account = (name, school_id, role, section_id) =>
    a("account", { name, school_id, role, section_id });
  const tom = await account("Tom", "002", "teacher"),
    kid = await account("Sara", "003", "student", section_id),
    outsider = await account("John", "004", "student", other);
  await add("assignments", "", { teacher_id: tom.id, section_id, subject_id });
  await t("login", { code: tom.code });
  await x("login", { code: outsider.code });
  const png = PNG.sync.read(await QR.toBuffer(kid.code, { scale: 8 }));
  const scan = jsQR(new Uint8ClampedArray(png.data), png.width, png.height);
  const [first] = await Promise.all([
    s("login", { code: scan.data }),
    s2("login", { code: kid.code }),
  ]);
  const more = Array.from({ length: 6 }, () => client());
  for (const phone of more) await phone("login", { code: kid.code });
  const deviceCount = async () => {
    const rows = (await a("state")).accounts.filter((row) => row.id === kid.id);
    assert.equal(rows.length, 1);
    return rows[0].device_count;
  };
  assert.equal(await deviceCount(), 8);
  for (const phone of [s, s2, ...more])
    assert.equal((await phone("state")).me.id, kid.id);
  await client(secret(), first.session)("state", {}, "session");
  await s("logout");
  await s("state", {}, "session");
  await s2("state");
  assert.equal(await deviceCount(), 7);
  await s("login", { code: kid.code });
  await s("login", { code: kid.code });
  assert.equal(await deviceCount(), 8);
  await s2("state");
  await a("reset", { id: kid.id });
  for (const phone of [s, s2, ...more]) await phone("state", {}, "session");
  assert.equal(await deviceCount(), 0);
  await s2("login", { code: kid.code });
  console.log(
    "PASS 8 devices, concurrent QR and manual login, session binding, independent logout, admin reset",
  );
  const { scheduleDate: day, tomorrow } = await s2("state");
  await a("catalog", { kind: "calendar", day, school: true, name: "Open" });
  const schedule = {
    section_id,
    class_id,
    year_id,
    month: day.slice(0, 7),
    csv: template + "\n" + day + ",1,Math,002,09:00,10:00",
  };
  assert.deepEqual((await a("preview", schedule)).errors, []);
  await a(
    "publish",
    { ...schedule, csv: schedule.csv + "\n" + day + ",8,Math,,," },
    "csv",
  );
  await a("publish", schedule);
  const lessons = (await s2("state")).lessons;
  assert.equal(lessons.length, 7);
  assert.equal(lessons[0].teacher, "Tom");
  assert.equal(lessons[1].subject_id, null);
  assert.equal((await x("state")).lessons.length, 0);
  await a("catalog", { kind: "calendar", day, school: false, name: "عطلة" });
  assert.equal((await s2("state")).calendar.school, false);
  await a("catalog", { kind: "calendar", day, school: true, name: "Open" });
  assert.equal(
    (await a("monthly", { id: (await a("state")).schedules[0].id })).rows
      .length,
    1,
  );
  console.log(
    "PASS timetable preview, validation, 7 slots and section isolation",
  );
  const post = {
    title: "Title",
    body: "Text",
    files: [
      {
        name: "test.png",
        data: (await QR.toBuffer("file")).toString("base64"),
      },
    ],
  };
  const homework = {
    ...post,
    audience: "homework",
    section_id,
    subject_id,
    due: day,
  };
  await t("post", { ...homework, section_id: other }, "forbidden");
  await s2("post", homework, "forbidden");
  await t("state");
  await x("state");
  await pool.query(
    "update usage_daily set upload_bytes=62914560 where uid=$1",
    [tom.id],
  );
  await t("post", homework, "quota");
  await pool.query("update usage_daily set upload_bytes=0 where uid=$1", [
    tom.id,
  ]);
  await pool.query("update usage_daily set requests=30000 where uid=$1", [
    outsider.id,
  ]);
  await x("state", {}, "quota");
  await pool.query("update usage_daily set requests=0 where uid=$1", [
    outsider.id,
  ]);
  console.log("PASS API and upload quota boundaries");
  await t(
    "post",
    { ...homework, files: [{ name: "x.png", data: "YQ==" }] },
    "file",
  );
  await t("post", homework);
  const hw = (await s2("state")).posts[0];
  assert.equal((await x("state")).posts.length, 0);
  await s2("read", { id: hw.id, done: true });
  assert.ok((await s2("state")).posts[0].done);
  await s2("file", { id: hw.files[0].id });
  await x("file", { id: hw.files[0].id }, "forbidden");
  const grade = {
    term_id,
    student_id: kid.id,
    section_id,
    subject_id,
    name: "Quiz",
    day,
    score: 9,
    maximum: 10,
  };
  await t("grade", { ...grade, score: 11 }, "score");
  await t("grade", grade);
  const g = (await s2("state")).grades[0];
  assert.equal(+g.score, 9);
  await t("grade", { ...grade, id: g.id, score: 10 });
  assert.equal((await x("state")).grades.length, 0);
  assert.equal(+(await t("state")).grades[0].score, 10);
  await s2("grade", grade, "forbidden");
  await t("grade", { ...grade, student_id: outsider.id }, "forbidden");
  await s2("account", {}, "forbidden");
  console.log(
    "PASS homework, receipts, file permissions, grades and direct authorization",
  );
  for (const [sender, id] of [
    [t, tom.id],
    [a, 1],
  ]) {
    await sender("send", { peer: kid.id, body: "Hello" });
    assert.equal((await s2("pulse")).counts[0].n, 1);
    assert.equal((await s2("thread", { peer: id })).messages[0].body, "Hello");
    await s2("send", { peer: id, body: "Reply" });
    assert.equal(
      (await sender("thread", { peer: kid.id })).messages[1].body,
      "Reply",
    );
    await x("thread", { peer: id }, "forbidden");
  }
  await a("post", { ...post, audience: "teachers" });
  const priv = (await t("state")).posts[0];
  await s2("read", { id: priv.id }, "forbidden");
  await s2("file", { id: priv.files[0].id }, "forbidden");
  await t("post", { ...post, audience: "teachers" }, "forbidden");
  await t("post", { ...post, audience: "all" });
  assert.deepEqual(
    (await s2("state")).posts.map((p) => p.audience),
    ["all", "homework"],
  );
  console.log(
    "PASS private conversations, unread and school vs teacher audiences",
  );
  // Keep this history record separate from the coverage test for today.
  const mark = { student_id: kid.id, section_id, day: tomorrow, status: "absent" };
  await t("attendance", mark);
  await a("attendance", { ...mark, status: "late" });
  await t("attendance", { ...mark, section_id: other }, "forbidden");
  const history = {
    from: mark.day,
    to: mark.day,
    section_id,
    status: "late",
    student_id: kid.id,
  };
  const records = (await a("history", history)).records;
  assert.equal(records.length, 1);
  assert.equal(records[0].editor_name, "Principal");
  assert.equal(
    (
      await pool.query(
        "select from audit where action in ('grade','attendance')",
      )
    ).rowCount,
    4,
  );
  await s2("prefs", { prefs: { lang: "en", theme: "dark", sound: true } });
  assert.equal((await s2("state")).me.prefs.theme, "dark");
  if (process.argv.includes("--flutter")) {
    const second = await account("Manager", "009", "admin");
    const child = spawn(
      windows ? "cmd.exe" : "flutter",
      [
        ...(windows ? ["/d", "/c", "flutter.bat"] : []),
        "test",
        "--no-pub",
        "--dart-define=API_URL=http://127.0.0.1:" + server.address().port,
        "test_live/client.dart",
      ],
      {
        cwd: "../mobile",
        windowsHide: true,
        stdio: "inherit",
        env: { ...process.env, SCHOOL_TEST_CODE: second.code },
      },
    );
    await new Promise((resolve, reject) => {
      child.on("error", reject);
      child.on("exit", (code) =>
        code ? reject(Error("Flutter failed")) : resolve(),
      );
    });
  }
  const today = (await a("state")).today;
  await t("attendance", { ...mark, day: today, status: "absent" });
  const overview = await a("state");
  assert.deepEqual(overview.coverage, { recorded: 1, absent: 1, missing: 1 });
  assert.equal(overview.activity[0].action, "attendance");
  assert.deepEqual(Object.keys(overview.activity[0]).sort(), [
    "action",
    "created",
    "name",
  ]);
  for (const nonAdmin of [t, s2]) {
    const data = await nonAdmin("state");
    assert.ok(!("coverage" in data || "activity" in data));
  }
  console.log(
    "PASS admin-only attendance coverage and restricted activity fields",
  );
  await s("login", { code: kid.code });
  const exported = await s("export", { id: outsider.id });
  assert.equal(exported.profile.id, kid.id);
  assert.equal(exported.grades.length, 1);
  assert(!("hash" in exported.profile));
  const limited = await pool.connect();
  try {
    await limited.query("begin; set local role baghdadia_runtime");
    assert.equal((await limited.query("select * from messages")).rowCount, 0);
    await limited.query(
      "select set_config('school.uid',$1,true),set_config('school.role','student',true)",
      [String(outsider.id)],
    );
    assert.equal((await limited.query("select * from grades")).rowCount, 0);
    await assert.rejects(limited.query("select detail from audit"), {
      code: "42501",
    });
  } finally {
    await limited.query("rollback");
    limited.release();
  }
  await s("mfaStart", { code: kid.code }, "forbidden");
  process.env.READ_ONLY = "1";
  await a("disable", { id: kid.id }, "maintenance");
  await s("state");
  delete process.env.READ_ONLY;
  console.log("PASS own export, RLS, restricted grants, maintenance mode");
  await a("disable", { id: kid.id });
  await s("state", {}, "session");
  await s2("state", {}, "session");
  await a("activate", { id: kid.id });
  await s2("login", { code: kid.code });
  await s("login", { code: kid.code });
  await a("delete", { id: kid.id, confirm: true });
  await s("state", {}, "session");
  await s2("state", {}, "session");
  await s2("login", { code: kid.code }, "credentials");
  await a("withdraw", { id: priv.id });
  await t("file", { id: priv.files[0].id }, "forbidden");
  await a("reissue", { id: tom.id, code: "weak" }, "weak");
  const t2 = client();
  await t2("login", { code: tom.code });
  await t("state");
  const changed = await a("reissue", { id: tom.id });
  await t2("state", {}, "session");
  await t("state", {}, "session");
  await t("login", { code: tom.code }, "credentials");
  await t("login", { code: changed.code });
  assert.equal((await a("history", history)).records.length, 1);
  const second = client();
  await second("login", { code: adminCode });
  await a("mfaStart", { code: secret() }, "credentials");
  const { uri } = await a("mfaStart", { code: adminCode });
  const otp = URI.parse(uri);
  const nextStep = () => otp.generate({ timestamp: Date.now() + 30000 });
  const past = otp.generate({ timestamp: Date.now() - 30000 });
  await second("mfaEnable", { otp: past }, "forbidden");
  await a("mfaEnable", { otp: past });
  await second("state", {}, "session");
  assert.equal((await a("state")).me.mfa, true);
  await second("login", { code: adminCode }, "otpRequired");
  await second("login", { code: adminCode, otp: past }, "otpInvalid");
  await second("login", { code: adminCode, otp: otp.generate() });
  await second("mfaDisable", { code: adminCode, otp: nextStep() });
  assert.equal((await second("state")).me.mfa, false);
  console.log(
    "PASS admin TOTP enrollment, revocation, replay rejection, sign-in, disable",
  );
  const { reserve } = await import("./budget.mjs");
  const caps = {
    PAID_ENABLED: "1",
    DAILY_CENTS: 100,
    MONTHLY_CENTS: 100,
    USER_DAILY_CENTS: 100,
  };
  assert.equal(await reserve(pool, 1, secret(), 1, {}), false);
  const id = secret();
  const results = await Promise.all(
    [id, id].map((op) => reserve(pool, 1, op, 50, caps)),
  );
  assert.equal(results.filter(Boolean).length, 1);
  assert.equal(await reserve(pool, 1, secret(), 50, caps), true);
  assert.equal(await reserve(pool, 1, secret(), 1, caps), false);
  assert.equal((await pool.query("select * from budget_alerts")).rowCount, 6);
  console.log(
    "PASS spending caps, concurrent duplicate, default off, alert thresholds",
  );
  await pool.query("update attempts set n=25");
  await t("login", { code: changed.code }, "limit");
  console.log("PASS moderation, replacement, rate limits, record retention");
  console.log(
    "PASS attendance corrections, filters, audit, preferences, disable, activate, delete",
  );
} finally {
  server.close();
  await pool.end();
  if (windows) {
    ctl("stop");
    rmSync(".pgtest" + process.pid, { recursive: true });
  } else await pg.stop();
}
