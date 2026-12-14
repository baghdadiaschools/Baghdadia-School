import { test } from "node:test";
import { once } from "node:events";
import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import express from "express";
import { safeFile, throttle } from "./guard.mjs";

test("window resets and separates callers", () => {
  assert(throttle("first", 1, 1));
  assert(!throttle("first", 1, 1000));
  assert(throttle("second", 1, 1000));
  assert(throttle("first", 1, 60001));
});
test("attachment validation", () => {
  const check = (s, name = "book.pdf") => {
    const b = Buffer.from(s);
    return safeFile(name, b, b.toString("base64"), "pdf");
  };
  assert(check("%PDF-1.7\n%%EOF"));
  assert(!check("%PDF-1.7\n/JavaScript\n%%EOF"));
  assert(!check("%PDF-1.7\n%%EOF", "name\u202epdf.pdf"));
  assert(!check("%PDF-1.7"));
});
test("origin lock, edge address and static file boundaries", async () => {
  const secret = randomBytes(32).toString("hex");
  process.env.ORIGIN_SECRET = secret;
  process.env.PUBLIC_ORIGIN = "https://school.example";
  delete process.env.RENDER;
  const { guard } = await import("./guard.mjs?locked");
  const app = express();
  app.use(guard);
  app.use((req, res) => res.json({ address: req.clientAddress }));
  const server = app.listen(0, "127.0.0.1");
  await once(server, "listening");
  try {
    const get = (s, headers = {}) =>
      fetch("http://127.0.0.1:" + server.address().port + s, { headers });
    assert.equal((await get("/")).status, 403);
    const headers = { "X-School-IP": "192.0.2.2", "X-Origin-Verify": secret };
    assert.equal((await get("/healthz")).status, 200);
    assert.equal((await (await get("/", headers)).json()).address, "192.0.2.2");
    for (const path of [
      "/.env",
      "/assets/main.dart.js.map",
      "/storage.db.bak",
      "/db.dump",
    ])
      assert.equal((await get(path, headers)).status, 404);
  } finally {
    server.close();
  }
});
