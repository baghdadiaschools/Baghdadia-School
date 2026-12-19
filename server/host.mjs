import { app, migrate, pool, bootstrap, runtime } from "./main.mjs";
import { event, timeouts } from "./guard.mjs";
import { fileURLToPath } from "node:url";
import express from "express";
import { createRequire } from "node:module";
const resolve = createRequire(import.meta.url).resolve;

export async function prepareWebsite() {
  await migrate();
  if (!(await pool.query("select 1 from accounts limit 1")).rowCount) {
    const code = process.env.INITIAL_ADMIN_CODE;
    if (!code || !/^[!-~]{32,100}$/.test(code))
      throw Error(
        "Set INITIAL_ADMIN_CODE to a securely generated random value",
      );
    await bootstrap("إدارة المدرسة", "00001", code);
  }
  delete process.env.INITIAL_ADMIN_CODE;
  if (runtime !== pool) {
    const status = await runtime.query(
      "select row_security_active('public.messages') protected, has_table_privilege('public.accounts','select') readable",
    );
    if (!status.rows[0].protected || !status.rows[0].readable)
      throw Error("Invalid database runtime permissions");
  }
  if (process.env.RENDER === "true") app.set("trust proxy", 1);
  // Coalesce concurrent health probes without caching any user response.
  let health,
    refreshAt = 0;
  app.get("/healthz", async (_req, res) => {
    if (Date.now() >= refreshAt) {
      refreshAt = Date.now() + 3000;
      health = pool.query("select 1 from migrations where version=4");
    }
    const { rowCount } = await health;
    res
      .status(rowCount ? 200 : 503)
      .set("Cache-Control", "no-store")
      .json({ ready: !!rowCount });
  });
  app.get("/qr-reader.js", (_req, res) => res.sendFile(resolve("jsqr")));
  app.get("/qr-reader-license.txt", (_req, res) =>
    res.type("text/plain").sendFile(resolve("jsqr/LICENSE")),
  );
  app.use(
    express.static(
      fileURLToPath(new URL("../mobile/build/web/", import.meta.url)),
      {
        index: "index.html",
        etag: true,
        maxAge: 0,
        setHeaders(res, path) {
          res.set(
            "Cache-Control",
            /\.(?:mp4|woff2?|ttf|otf|png|wasm|wav)$/i.test(path)
              ? "public, max-age=300, s-maxage=3600"
              : "no-cache",
          );
        },
        dotfiles: "deny",
      },
    ),
  );
  app.use((_err, req, res, next) => {
    event("host_error");
    if (res.headersSent) return res.destroy();
    res.status(503).set("Cache-Control", "no-store").json({ error: "server" });
  });
}
// Retired Render origin. Do not open the old database or accept stale writes.
// Never redirect POST bodies, credentials or query strings to another host.
export function retiredOrigin() {
  const site = express();
  site.disable("x-powered-by");
  site.use((req, res) => {
    res.set({
      "Cache-Control": "no-store",
      "Referrer-Policy": "no-referrer",
      "X-Content-Type-Options": "nosniff",
    });
    if (req.method === "GET" || req.method === "HEAD") {
      if (req.path === "/healthz") return res.json({ retired: true });
      if (!req.path.startsWith("/api/"))
        return res.redirect(302, "https://baghdadia-school.pages.dev/");
    }
    res.status(410).json({ error: "maintenance" });
  });
  return site;
}
if (
  process.argv[1] === fileURLToPath(import.meta.url) &&
  process.env.RENDER === "true"
) {
  timeouts(retiredOrigin().listen(Number(process.env.PORT || 4100), "0.0.0.0"));
} else if (process.argv[1] === fileURLToPath(import.meta.url)) {
  try {
    await prepareWebsite();
    const server = timeouts(
      app.listen(Number(process.env.PORT || 4100), "0.0.0.0"),
    );
    const cleanup = async () => {
      try {
        await pool.query(`delete from attempts where until_at<now()-interval '1 day';
          delete from usage_daily where day<current_date-35;
          delete from second_factors where expires<now();
          delete from sessions where expires<now();
          delete from devices d where enrolled<now()-interval '31 days' and not exists (select from sessions s where s.uid=d.uid and s.proof=d.proof);
          delete from school_preview.guest_sessions where expires<now()`);
      } catch {
        event("cleanup_failed");
      }
    };
    setInterval(cleanup, 3600000).unref();
    process.once("SIGTERM", () =>
      server.close(async () => {
        if (runtime !== pool) await runtime.end();
        await pool.end();
      }),
    );
  } catch {
    event("startup_failed");
    process.exitCode = 1;
    await pool.end();
    if (runtime !== pool) await runtime.end();
  }
}
