import { tables } from "./schema.mjs";
import { randomBytes } from "node:crypto";
// Read one repeatable-read transaction. No student data is written to disk or logs.
export async function extract(db, env, guest) {
  const version = (await db.query("select max(version) as v from migrations"))
    .rows[0].v;
  if (version !== 4) throw Error("Unexpected schema");
  const relations = {};
  let size = 0;
  for (const name of tables) {
    const result = await db.query({
      text: "select * from public." + name,
      rowMode: "array",
    });
    const columns = result.fields.map((f) => f.name);
    const rows = result.rows.map((row) =>
      row.map((x) => (Buffer.isBuffer(x) ? x.toString("base64") : x)),
    );
    relations[name] = { columns, rows };
    size += Buffer.byteLength(JSON.stringify(relations[name]));
    if (size > 11 * 1024 * 1024) throw Error("Use a chunked migration");
  }
  return {
    version,
    relations,
    pepper: env.PEPPER,
    guest,
    zone: env.SCHOOL_TZ || "Asia/Baghdad",
    stamp: randomBytes(32).toString("hex"),
  };
}
