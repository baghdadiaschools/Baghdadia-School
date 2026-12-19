// Temporary, single-instance Render migration. No export response and no caller-specified destination.
import { createHash, timingSafeEqual } from "node:crypto";
import { createServer } from "node:http";
import { extract } from "./snapshot.mjs";
const destination = "https://baghdadia-api.baghdadiaschools.workers.dev";
const fingerprint =
  "172792988b5fe003b3fa114bff9124abbbe7eee73ea53903bba03fe481dbf306";
const deadline = 1797689423128;
function send(res, status, result) {
  res.writeHead(status, {
    "Content-Type": "application/json",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
  });
  res.end(JSON.stringify(result));
}
async function call(path, token, data) {
  const r = await fetch(destination + path, {
    method: "POST",
    redirect: "error",
    headers: { Authorization: token, "Content-Type": "application/json" },
    body: JSON.stringify(data),
    signal: AbortSignal.timeout(40000),
  });
  if (!r.ok) throw Error("upstream");
  return r.json();
}
export async function handoff(app, pool, guest) {
  await pool.query(
    "create table if not exists school_handoff(id int primary key check(id=1),stamp text not null)",
  );
  let busy = false,
    locked = (await pool.query("select 1 from school_handoff")).rowCount > 0;
  let active = 0;
  return createServer(async (req, res) => {
    if (req.url === "/healthz") return app(req, res);
    if (!["/handoff/check", "/handoff/copy"].includes(req.url)) {
      if (locked || busy) return send(res, 503, { error: "maintenance" });
      active++;
      res.once("close", () => active--);
      return app(req, res);
    }
    const key = req.headers.authorization || "";
    if (
      req.method !== "POST" ||
      Date.now() > deadline ||
      !process.env.RENDER ||
      req.headers["x-forwarded-proto"] !== "https" ||
      key.length !== 64 ||
      !timingSafeEqual(
        createHash("sha256").update(key).digest(),
        Buffer.from(fingerprint, "hex"),
      )
    )
      return send(res, 404, {});
    if (busy || locked) return send(res, 409, {});
    const commit = req.url.endsWith("copy");
    busy = true;
    let db;
    let stage = "drain";
    try {
      for (let i = 0; active && i < 100; i++)
        await new Promise((r) => setTimeout(r, 75));
      if (active) throw Error();
      stage = "preflight";
      if ((await call("/status", key)).stamp) throw Error();
      stage = "snapshot";
      db = await pool.connect();
      await db.query("begin isolation level repeatable read");
      const data = await extract(db, process.env, guest);
      const count = Object.values(data.relations).reduce(
        (n, x) => n + x.rows.length,
        0,
      );
      stage = "verify";
      const verify = async (path) => {
        const report = await call(path, key, data);
        if (
          report.total !== count ||
          report.stamp !== data.stamp ||
          report.tables !== Object.keys(data.relations).length
        )
          throw Error();
      };
      await verify("/verify");
      if (commit) {
        stage = "seal";
        await db.query("insert into school_handoff values(1,$1)", [data.stamp]);
        await db.query("commit");
        locked = true;
        stage = "copy";
        try {
          await verify("/import");
        } catch {
          const current = await call("/status", key);
          if (!current.stamp) {
            await db.query("delete from school_handoff where stamp=$1", [
              data.stamp,
            ]);
            locked = false;
          }
          if (current.stamp !== data.stamp) throw Error();
        }
      } else await db.query("rollback");
      send(res, 200, {
        verified: true,
        copied: commit,
        tables: Object.keys(data.relations).length,
        rows: count,
      });
    } catch {
      if (db) await db.query("rollback").catch(() => {});
      send(res, 503, { stage, locked });
    } finally {
      db?.release();
      busy = false;
    }
  });
}
