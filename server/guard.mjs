import express from "express";
import { createHash, timingSafeEqual } from "node:crypto";
import { isIP } from "node:net";

const hash = (x) => createHash("sha256").update(x).digest();
export const same = (a, b) => timingSafeEqual(hash(a), hash(b));
const limits = new Map();
export function throttle(key, max, now = Date.now()) {
  let count = limits.get(key);
  if (!count || count.until <= now) {
    if (limits.size >= 20000) {
      for (const [k, v] of limits) if (v.until <= now) limits.delete(k);
      if (limits.size >= 20000) return false;
    }
    count = { until: now + 60000, n: 0 };
    limits.set(key, count);
  }
  return ++count.n <= max;
}
export function event(type) {
  if (throttle("log:" + type, 10))
    console.warn(
      JSON.stringify({ event: type, time: new Date().toISOString() }),
    );
}
export function reject(res, key = "limit", status = 429) {
  if (status === 429) res.set("Retry-After", "60");
  event(key);
  return res
    .status(status)
    .set("Cache-Control", "no-store")
    .json({ error: key });
}
const parseSmall = express.json({ limit: "4kb", inflate: false });
const parseNormal = express.json({ limit: "64kb", inflate: false });
const parseUpload = express.json({ limit: "13mb", inflate: false });
const parsePreview = express.json({ limit: "512kb", inflate: false });
const actions = new Set(
  "login state logout pulse history monthly preview publish thread send read post withdraw file grade attendance catalog remove account disable activate reset reissue delete prefs export mfaStart mfaEnable mfaDisable".split(
    " ",
  ),
);
const reads = new Set(
  "state logout pulse history monthly preview thread file export".split(" "),
);
const originSecret = process.env.ORIGIN_SECRET;
const publicOrigin = process.env.PUBLIC_ORIGIN;
if (originSecret && (!publicOrigin || originSecret.length < 32))
  throw Error("Set a strong ORIGIN_SECRET and PUBLIC_ORIGIN together");
let uploads = 0;
export async function guard(req, res, next) {
  res.set(
    "Permissions-Policy",
    "camera=(self), microphone=(), geolocation=(), payment=(), usb=(), display-capture=()",
  );
  const get = req.method === "GET" || req.method === "HEAD";
  if (get && req.path === "/healthz") return next();
  if (originSecret && !same(originSecret, req.get("X-Origin-Verify") || ""))
    return reject(res, "forbidden", 403);
  const ip = originSecret ? req.get("X-School-IP") : req.ip;
  if (!isIP(ip)) return reject(res, "invalid", 400);
  req.clientAddress = ip;
  if (process.env.RENDER === "true" && !req.secure)
    return reject(res, "forbidden", 403);
  if (get) {
    let path;
    try {
      path = decodeURIComponent(req.path);
    } catch {
      return res.sendStatus(400);
    }
    if (
      /(?:^|\/)\.|\\|(?:~|\.(?:map|env|sql|log|bak|zip|key|pem|dump|p12|properties|dart))$/i.test(
        path,
      )
    )
      return res.sendStatus(404);
    if (!throttle("static:" + ip, 1800)) return reject(res);
    return next();
  }
  res.set("Cache-Control", "no-store");
  const action = req.path.slice(5);
  if (
    req.method !== "POST" ||
    !req.path.startsWith("/api/") ||
    !actions.has(action)
  )
    return res.sendStatus(404);
  const origin = req.get("Origin");
  if (
    req.get("Sec-Fetch-Site") === "cross-site" ||
    (origin &&
      origin !== (publicOrigin || req.protocol + "://" + req.get("host")))
  )
    return reject(res, "forbidden", 403);
  if (
    !throttle("api:" + ip, 1200) ||
    (action === "login" && !throttle("login:" + ip, 90))
  )
    return reject(res);
  if (!req.is("application/json") && action !== "logout")
    return reject(res, "invalid", 415);
  if (process.env.READ_ONLY === "1" && !reads.has(action))
    return reject(res, "maintenance", 503);
  if (action === "login") return parseSmall(req, res, next);
  if (
    !/^(?:guest_)?[a-f0-9]{64}$/.test(req.get("Authorization") || "") ||
    !/^[a-f0-9]{64}$/.test(req.get("X-Device") || "")
  )
    return reject(res, "session", 401);
  if (
    [
      "publish",
      "post",
      "preview",
      "file",
      "history",
      "export",
      "account",
      "reissue",
      "mfaStart",
    ].includes(action) &&
    !throttle("heavy:" + ip, 140)
  )
    return reject(res);
  if (action === "post" || action === "publish") {
    if (req.get("X-Preview-Role")) return parseSmall(req, res, next);
    if (uploads >= 3) return reject(res);
    uploads++;
    res.once("close", () => uploads--);
    if (!(await req.app.locals.uploadAllowed(req, action)))
      return reject(res, "forbidden", 403);
    return parseUpload(req, res, next);
  }
  return (action === "preview" ? parsePreview : parseNormal)(req, res, next);
}
export function timeouts(server) {
  server.headersTimeout = 12000;
  server.requestTimeout = 45000;
  server.keepAliveTimeout = 5000;
  server.maxRequestsPerSocket = 500;
  server.setTimeout(55000);
  return server;
}
export function safeFile(name, data, base64, ext) {
  if (
    !/^[^.].*\.[a-z0-9]+$/i.test(name) ||
    /[\u007f-\u009f\u202a-\u202e\u2066-\u2069:*?"<>|]/.test(name) ||
    data.toString("base64") !== base64
  )
    return false;
  if (ext === "png")
    return (
      data.length >= 45 &&
      data.toString("ascii", 12, 16) === "IHDR" &&
      data.subarray(-12).toString("hex") === "0000000049454e44ae426082" &&
      pixels(data.readUInt32BE(16), data.readUInt32BE(20))
    );
  if (ext === "pdf") {
    const content = data
      .toString("latin1")
      .replace(/#([\da-f]{2})/gi, (_, x) =>
        String.fromCharCode(parseInt(x, 16)),
      );
    return (
      /^%PDF-[12]\.\d/.test(content) &&
      /%%EOF\s*$/.test(content.slice(-1024)) &&
      !/\/(?:JavaScript|JS|Launch|OpenAction|AA|RichMedia|EmbeddedFile|XFA)\b/i.test(
        content,
      )
    );
  }
  if (data.subarray(-2).toString("hex") !== "ffd9") return false;
  for (let i = 2; i + 9 < data.length;) {
    if (data[i++] !== 255) return false;
    if (data[i] === 255) continue;
    const marker = data[i++],
      len = data.readUInt16BE(i);
    if (len < 2 || i + len > data.length) return false;
    if ([192, 193, 194].includes(marker))
      return pixels(data.readUInt16BE(i + 3), data.readUInt16BE(i + 5));
    i += len;
  }
  return false;
}
const pixels = (x, y) => x > 0 && y > 0 && x * y <= 32000000;
