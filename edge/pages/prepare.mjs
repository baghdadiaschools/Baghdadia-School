import { createRequire } from "node:module";
import {
  copyFileSync,
  mkdirSync,
  readdirSync,
  writeFileSync,
  lstatSync,
} from "node:fs";
import { dirname, join, relative, sep } from "node:path";
import { fileURLToPath } from "node:url";
const root = fileURLToPath(new URL("../../mobile/build/", import.meta.url));
const source = join(root, "web"),
  out = join(root, "cloudflare");
const req = createRequire(
  new URL("../../server/package.json", import.meta.url),
);
const files = new Map();
for (const e of readdirSync(source, { recursive: true, withFileTypes: true })) {
  if (e.isSymbolicLink()) throw Error("Unexpected link");
  if (!e.isFile()) continue;
  const path = join(e.parentPath, e.name);
  const name = relative(source, path).split(sep).join("/");
  if (/(^|\/)\.|\.(symbols|map)$/.test(name)) continue;
  if (
    !/^(?:(?:assets|canvaskit)\/[\w./-]+\.(?:js|bin|wasm|json|wav|png|mp4|ttf|otf|txt|frag)|assets\/NOTICES|(?:flutter_bootstrap|flutter_service_worker|flutter|guest|main\.dart|qr|sounds)\.js|(?:apple-touch-icon|icon-192)\.png|index\.html|version\.json|manifest\.webmanifest)$/.test(
      name,
    )
  )
    throw Error("Review unexpected asset " + name);
  files.set(name, path);
}
if (!files.has("main.dart.js"))
  throw Error("Build the Flutter web release first");
files.set("qr-reader.js", req.resolve("jsqr"));
files.set("qr-reader-license.txt", req.resolve("jsqr/LICENSE"));
files.set("_headers", new URL("headers.txt", import.meta.url));
files.set("_worker.js", new URL("gateway.mjs", import.meta.url));
mkdirSync(out, { recursive: true });
if (lstatSync(out).isSymbolicLink()) throw Error("Unexpected link");
for (const e of readdirSync(out, { recursive: true, withFileTypes: true })) {
  const name = relative(out, join(e.parentPath, e.name)).split(sep).join("/");
  if (
    e.isSymbolicLink() ||
    (!e.isDirectory() && !files.has(name) && name !== "_routes.json")
  )
    throw Error("Unexpected staging file");
}
for (const [name, file] of files) {
  const target = join(out, name);
  mkdirSync(dirname(target), { recursive: true });
  copyFileSync(file, target);
}
writeFileSync(
  join(out, "_routes.json"),
  JSON.stringify({ version: 1, include: ["/api/*", "/healthz"], exclude: [] }),
);
console.log("Prepared", files.size, "release files");
