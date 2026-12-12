import { app, migrate, pool, bootstrap } from "./main.mjs";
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
  if (process.env.RENDER === "true") app.set("trust proxy", 1);
  app.get("/healthz", async (_req, res) => {
    const { rowCount } = await pool.query(
      "select 1 from migrations where version=2",
    );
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
        dotfiles: "deny",
      },
    ),
  );
}
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  await prepareWebsite();
  app.listen(Number(process.env.PORT || 4100), "0.0.0.0");
}
