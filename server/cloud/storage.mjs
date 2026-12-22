import { createCipheriv, createDecipheriv, randomBytes } from "node:crypto";
const booleans = new Set([
  "active",
  "deleted",
  "school",
  "done",
  "seen",
  "withdrawn",
  "read",
]);
function bind(value) {
  if (value == null) return null;
  if (typeof value === "boolean") return Number(value);
  if (Buffer.isBuffer(value))
    return value.buffer.slice(
      value.byteOffset,
      value.byteOffset + value.byteLength,
    );
  if (typeof value === "object") return JSON.stringify(value);
  return value;
}
// SQL text comes exclusively from the server. Bind repeated and reordered parameters by position.
export function query(sql, text, ...args) {
  const bindings = [];
  const statement = text.replace(/\$(\d+)/g, (_, index) => {
    bindings.push(bind(args[Number(index) - 1]));
    return "?";
  });
  const rows = sql.exec(statement, ...bindings).toArray();
  for (const row of rows) {
    for (const k of Object.keys(row)) {
      if (booleans.has(k) && row[k] != null) row[k] = Boolean(row[k]);
      if (k === "prefs" || k === "files") row[k] = JSON.parse(row[k]);
      if ((k === "score" || k === "maximum") && row[k] != null)
        row[k] = String(row[k]);
    }
  }
  return rows;
}
// Calendar dates belong to the school, independent of the device time zone.
// Noon advances the lessons. Midnight changes the label and calendar date only.
export function schoolClock(zone, now = Date.now()) {
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone: zone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
    hourCycle: "h23",
  }).formatToParts(now);
  const { year, month, day, hour, minute, second } = Object.fromEntries(
    parts.map((p) => [p.type, p.value]),
  );
  const today = `${year}-${month}-${day}`;
  const tomorrow = new Date(Date.parse(today) + 86400000)
    .toISOString()
    .slice(0, 10);
  const elapsed =
    (Number(hour) * 3600 + Number(minute) * 60 + Number(second)) * 1000;
  const beforeNoon = Number(hour) < 12;
  return {
    today,
    tomorrow,
    scheduleDate: beforeNoon ? today : tomorrow,
    rolloverMs: (beforeNoon ? 43200000 : 86400000) - elapsed - (now % 1000),
  };
}
export const localDay = (zone) => schoolClock(zone).today;
const limits = new Map();
export function throttle(key, max) {
  const now = Date.now();
  let count = limits.get(key);
  if (!count || count.until <= now) {
    if (limits.size >= 20000) {
      for (const [k, v] of limits) if (v.until <= now) limits.delete(k);
      if (limits.size >= 20000) return false;
    }
    limits.set(key, (count = { until: now + 60000, n: 0 }));
  }
  return ++count.n <= max;
}
// Keep the key that protects the original login pepper outside the SQLite backup.
export function wrap(pepper, key) {
  const iv = randomBytes(12),
    c = createCipheriv("aes-256-gcm", Buffer.from(key, "hex"), iv);
  const encrypted = Buffer.concat([c.update(pepper, "utf8"), c.final()]);
  return Buffer.concat([iv, c.getAuthTag(), encrypted]).toString("base64");
}
export function settings(sql, env) {
  const row = sql.exec("select * from school_config where id=1").toArray()[0];
  if (!row) return null;
  const b = Buffer.from(row.wrapped, "base64"),
    d = createDecipheriv(
      "aes-256-gcm",
      Buffer.from(env.DATA_KEY, "hex"),
      b.subarray(0, 12),
    );
  d.setAuthTag(b.subarray(12, 28));
  const pepper = Buffer.concat([d.update(b.subarray(28)), d.final()]).toString(
    "utf8",
  );
  const dailyLimit = Number(env.USER_REQUESTS_PER_DAY || 30000),
    uploadLimit = Number(env.USER_UPLOAD_MIB_PER_DAY || 60) * 1048576;
  if (
    ![dailyLimit, uploadLimit].every((n) => Number.isSafeInteger(n) && n >= 0)
  )
    throw Error("Invalid quotas");
  return { ...row, pepper, dailyLimit, uploadLimit };
}
