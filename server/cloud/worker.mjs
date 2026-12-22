import { DurableObject } from "cloudflare:workers";
import { createHmac } from "node:crypto";
import { initialize } from "./schema.mjs";
import { settings, throttle, schoolClock } from "./storage.mjs";
import { serve } from "./logic.mjs";
const actions = new Set(
  "login state logout pulse history monthly preview publish thread send read post withdraw file grade attendance catalog remove account disable activate reset reissue delete prefs export mfaStart mfaEnable mfaDisable".split(
    " ",
  ),
);
const reads = new Set(
  "state logout pulse history monthly preview thread file export".split(" "),
);
const heavy = new Set(
  "publish post preview file history export account reissue mfaStart".split(
    " ",
  ),
);
export function json(data, status = 200) {
  return Response.json(data, {
    status,
    headers: {
      "Cache-Control": "no-store",
      "Content-Security-Policy": "default-src 'none'; frame-ancestors 'none'",
      "Permissions-Policy":
        "camera=(self), microphone=(), geolocation=(), usb=(), payment=()",
      "Strict-Transport-Security": "max-age=31536000",
      "X-Content-Type-Options": "nosniff",
      "X-Frame-Options": "DENY",
      "Referrer-Policy": "no-referrer",
      ...(status === 429
        ? { "Retry-After": data.error === "quota" ? "86400" : "300" }
        : {}),
    },
  });
}
const fail = (error, status) => json({ error }, status);
export async function body(request, limit) {
  function check(n) {
    if (n > limit) throw Object.assign(Error(), { key: "file", status: 413 });
  }
  check(Number(request.headers.get("content-length")));
  if (!request.body) return {};
  const reader = request.body.getReader(),
    chunks = [];
  let size = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.byteLength;
    check(size);
    chunks.push(value);
  }
  if (!size) return {};
  try {
    return JSON.parse(Buffer.concat(chunks, size).toString("utf8"));
  } catch {
    throw Object.assign(Error(), { key: "invalid", status: 400 });
  }
}
export class School extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    ctx.storage.transactionSync(() => initialize(this.sql));
  }
  async fetch(request) {
    try {
      const config = settings(this.sql, this.env);
      if (!config) {
        const r = fail("maintenance", 503);
        r.headers.set("X-School-Status", "empty");
        return r;
      }
      const u = new URL(request.url),
        action = u.pathname.slice(5);
      if (
        u.pathname === "/healthz" &&
        ["GET", "HEAD"].includes(request.method)
      ) {
        const { today, tomorrow, scheduleDate } = schoolClock(config.zone);
        return json({
          ready: true,
          backend: "cloudflare-sqlite",
          zone: config.zone,
          today,
          tomorrow,
          scheduleDate,
        });
      }
      if (
        !u.pathname.startsWith("/api/") ||
        u.search ||
        request.method !== "POST" ||
        !actions.has(action)
      )
        return fail("invalid", 404);
      const h = request.headers,
        origin = h.get("origin");
      if (
        h.get("sec-fetch-site") === "cross-site" ||
        (origin !== null && origin !== u.origin)
      )
        return fail("forbidden", 403);
      const ip = h.get("cf-connecting-ip") || "unknown";
      if (
        !throttle("api:" + ip, 1200) ||
        (heavy.has(action) && !throttle("heavy:" + ip, 140))
      )
        return fail("limit", 429);
      if (
        h.has("content-encoding") ||
        (!/^application\/json(\s*;|$)/i.test(h.get("content-type") || "") &&
          action !== "logout")
      )
        return fail("invalid", 415);
      if (this.env.READ_ONLY === "1" && !reads.has(action))
        return fail("maintenance", 503);
      const digest = (x) =>
        createHmac("sha256", config.pepper).update(x).digest("hex");
      const auth = h.get("authorization") || "",
        device = h.get("x-device") || "";
      const upload = action === "publish" || action === "post";
      if (action !== "login") {
        if (
          !/^(?:guest_)?[a-f0-9]{64}$/.test(auth) ||
          !/^[a-f0-9]{64}$/.test(device)
        )
          return fail("session", 401);
        if (
          upload &&
          !h.has("x-preview-role") &&
          !this.sql
            .exec(
              "SELECT 1 FROM accounts a JOIN sessions s ON a.id=s.uid WHERE s.token=? AND s.proof=? AND s.expires>strftime('%Y-%m-%dT%H:%M:%fZ','now') AND a.active AND NOT a.deleted AND (a.role='admin' OR (a.role='teacher' AND ?='post'))",
              digest("session" + auth),
              digest("device" + device),
              action,
            )
            .toArray().length
        )
          return fail("forbidden", 403);
      }
      const limit =
        action === "login"
          ? 4096
          : upload && !h.has("x-preview-role")
            ? 13 * 1048576
            : action === "preview"
              ? 524288
              : 65536;
      if (upload && this.uploading) return fail("limit", 429);
      if (upload) this.uploading = true;
      let b;
      try {
        b = await body(request, limit);
      } finally {
        if (upload) this.uploading = false;
      }
      if (action === "login") {
        if (!throttle("login:" + ip, 90)) return fail("limit", 429);
        const now = new Date().toISOString();
        const row = this.sql
          .exec(
            "insert into attempts values(?,1,?) on conflict(key) do update set n=case when attempts.until_at<? then 1 else attempts.n+1 end, until_at=case when attempts.until_at<? then excluded.until_at else attempts.until_at end returning n",
            digest(ip),
            new Date(Date.now() + 300000).toISOString(),
            now,
            now,
          )
          .one();
        if (row.n > 25) return fail("limit", 429);
      }
      if (!this.cleanup || this.cleanup < Date.now()) {
        this.sql.exec(
          "delete from attempts where until_at<datetime('now','-1 day');delete from usage_daily where day<date('now','-35 days');delete from second_factors where expires<strftime('%Y-%m-%dT%H:%M:%fZ','now');delete from sessions where expires<strftime('%Y-%m-%dT%H:%M:%fZ','now');delete from devices where enrolled<datetime('now','-31 days') and not exists(select 1 from sessions where uid=devices.uid and proof=devices.proof);delete from guest_sessions where expires<strftime('%Y-%m-%dT%H:%M:%fZ','now');",
        );
        this.cleanup = Date.now() + 3600000;
      }
      return json(
        this.ctx.storage.transactionSync(() =>
          serve(this.sql, config, h, b, action, ip),
        ),
      );
    } catch (e) {
      if (e.key) return fail(e.key, e.status || 400);
      if (/UNIQUE constraint/i.test(e.message)) return fail("duplicate", 400);
      if (/FOREIGN KEY constraint/i.test(e.message)) return fail("linked", 400);
      if (/constraint failed|datatype mismatch|cannot store/i.test(e.message))
        return fail("invalid", 400);
      console.error("school_request_failed");
      return fail("server", 500);
    }
  }
}
export default {
  async fetch(request, env) {
    try {
      return await env.SCHOOL.getByName("school-v1").fetch(request);
    } catch {
      return fail("server", 503);
    }
  },
};
