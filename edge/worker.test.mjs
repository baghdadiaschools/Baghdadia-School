import { test } from "node:test";
import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import worker from "./worker.mjs";
test("only public assets cache, private requests stay bound to one origin", async (t) => {
  const env = {
    PUBLIC_ORIGIN: "https://school.example",
    ORIGIN_SECRET: randomBytes(32).toString("hex"),
  };
  const ip = "192.0.2.18";
  const pending = [];
  let stores = 0;
  globalThis.caches = {
    default: { match: async () => null, put: async () => stores++ },
  };
  const ctx = { waitUntil: (p) => pending.push(p) };
  let calls = 0;
  t.mock.method(globalThis, "fetch", async (url, opts) => {
    calls++;
    assert.equal(
      new URL(url).origin,
      "https://baghdadia-school-2slt.onrender.com",
    );
    assert.equal(opts.headers.get("x-school-ip"), ip);
    assert(opts.headers.get("x-origin-verify") === env.ORIGIN_SECRET);
    assert.equal(opts.headers.has("cookie"), false);
    assert.equal(opts.redirect, "manual");
    return new Response("ok", {
      headers: { "Cache-Control": "public, max-age=60" },
    });
  });
  const request = (path, method = "GET") =>
    worker.fetch(
      new Request(env.PUBLIC_ORIGIN + path, {
        method,
        headers: {
          "CF-Connecting-IP": ip,
          "X-School-IP": "invalid",
          Cookie: "sample=sample",
        },
      }),
      env,
      ctx,
    );
  assert.equal((await request("/api/state")).status, 405);
  await request("/api/state", "POST");
  await request("/main.dart.js");
  await request("/assets/assets/logo.png");
  await Promise.all(pending);
  assert.equal(calls, 3);
  assert.equal(stores, 1);
});
