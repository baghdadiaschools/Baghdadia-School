import { tables } from "./schema.mjs";
import { wrap, settings } from "./storage.mjs";
import { School as LiveSchool, json, body } from "./worker.mjs";
import { timingSafeEqual, createHash } from "node:crypto";
export { default } from "./worker.mjs";
// Temporary deployment only. Production has no import route.
function check(ok) {
  if (!ok) throw Error("Snapshot validation failed");
}
function snapshot(sql, env, data) {
  check(
    data.version === 4 &&
      typeof data.pepper === "string" &&
      data.pepper.length >= 32,
  );
  check(/^[a-f0-9]{64}$/.test(data.stamp));
  check(!settings(sql, env));
  new Intl.DateTimeFormat("en", { timeZone: data.zone }).format();
  let total = 0;
  for (const table of tables) {
    const { columns, rows } = data.relations[table];
    const schema = sql
      .exec("pragma table_info(" + table + ")")
      .toArray()
      .map((x) => x.name);
    check(
      schema.length === columns.length &&
        schema.every((k) => columns.includes(k)),
    );
    const stmt =
      "insert into " +
      table +
      "(" +
      columns.join(",") +
      ") values(" +
      columns.map(() => "?").join(",") +
      ")";
    for (const row of rows) {
      const values = row.map((x, i) => {
        if (x === null) return null;
        if (typeof x === "boolean") return +x;
        if (table === "files" && columns[i] === "data") {
          const bytes = Buffer.from(x, "base64");
          check(bytes.length <= 3145728 && bytes.toString("base64") === x);
          return bytes;
        }
        if (typeof x === "object") return JSON.stringify(x);
        return x;
      });
      sql.exec(stmt, ...values);
    }
    const count = sql.exec("select count(*) as n from " + table).one().n;
    check(count === rows.length);
    total += count;
  }
  check(!sql.exec("pragma foreign_key_check").toArray().length);
  check(
    sql
      .exec(
        "select count(*) as n from accounts where active and not deleted and role='admin' and hash is not null and lookup is not null",
      )
      .one().n > 0,
  );
  sql.exec(
    "insert into school_config values (1,?,?,?,?)",
    wrap(data.pepper, env.DATA_KEY),
    data.guest || "",
    data.zone,
    data.stamp,
  );
  check(settings(sql, env).pepper === data.pepper);
  return { total, tables: tables.length, stamp: data.stamp };
}
export class School extends LiveSchool {
  async fetch(request) {
    const path = new URL(request.url).pathname;
    if (!["/verify", "/import", "/status"].includes(path))
      return super.fetch(request);
    const auth = request.headers.get("authorization") || "";
    if (
      !this.env.IMPORT_KEY ||
      request.method !== "POST" ||
      auth.length !== 64 ||
      !timingSafeEqual(
        Buffer.from(createHash("sha256").update(auth).digest("hex")),
        Buffer.from(this.env.IMPORT_KEY),
      )
    )
      return json({}, 404);
    try {
      const existing = settings(this.sql, this.env);
      if (path === "/status") return json({ stamp: existing?.stamp || null });
      if (existing) return json({}, 409);
      const data = await body(request, 12 * 1024 * 1024);
      const rollback = Error("verified");
      let report;
      try {
        this.ctx.storage.transactionSync(() => {
          report = snapshot(this.sql, this.env, data);
          if (path === "/verify") throw rollback;
        });
      } catch (e) {
        if (e !== rollback) throw e;
      }
      check(Boolean(settings(this.sql, this.env)) === (path === "/import"));
      return json(report);
    } catch (e) {
      console.error("import_validation_failed");
      return json({ error: "import" }, 400);
    }
  }
}
