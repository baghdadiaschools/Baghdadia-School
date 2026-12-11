// Single-machine development database. Production uses a separately provisioned PostgreSQL service.
import EmbeddedPostgres from "embedded-postgres";
import { randomBytes } from "node:crypto";
import { existsSync, writeFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { createInterface } from "node:readline/promises";

const port = 25439,
  databaseDir = ".pg-local";
const secret = () => randomBytes(32).toString("hex");
if (!existsSync(".env"))
  writeFileSync(
    ".env",
    `NODE_ENV=development
DATABASE_URL=postgres://postgres:${secret()}@127.0.0.1:${port}/postgres
PEPPER=${secret()}
SCHOOL_TZ=Asia/Baghdad
HOST=127.0.0.1
PORT=4100
`,
    { flag: "wx", mode: 0o600 },
  );
process.loadEnvFile(".env");
const url = new URL(process.env.DATABASE_URL);
if (
  process.env.NODE_ENV !== "development" ||
  url.hostname !== "127.0.0.1" ||
  url.port !== String(port) ||
  url.pathname !== "/postgres" ||
  process.env.HOST !== "127.0.0.1"
)
  throw Error("local.mjs requires its own development .env");
const windows = process.platform === "win32";
const ctl = (...args) => {
  const r = spawnSync(
    "node_modules/@embedded-postgres/windows-x64/native/bin/pg_ctl.exe",
    ["-D", databaseDir, ...args],
    { stdio: "ignore" },
  );
  if (r.status !== 0)
    throw Error(
      "pg_ctl failed. Check .pg-local/dev.log and whether another copy is running.",
    );
};
const pg = new EmbeddedPostgres({
  databaseDir,
  port,
  user: "postgres",
  password: url.password,
  persistent: true,
  initdbFlags: ["--encoding=UTF8"],
  postgresFlags: ["-h", "127.0.0.1"],
  onLog: () => {},
});
if (!existsSync(databaseDir + "/PG_VERSION")) await pg.initialise();
if (windows)
  ctl(
    "start",
    "-l",
    databaseDir + "/dev.log",
    "-o",
    "-p " + port + " -h 127.0.0.1",
  );
else await pg.start();
const { app, migrate, bootstrap, pool } = await import("./main.mjs");
let server;
async function stop() {
  server?.close();
  await pool.end();
  if (windows) ctl("stop");
  else await pg.stop();
}
try {
  await migrate();
  if (process.argv.includes("--check")) {
    await pool.query((await import("node:fs")).readFileSync("dev.sql", "utf8"));
    console.log("Local migration and dev seed OK");
    await stop();
  } else {
    if (!(await pool.query("select from accounts limit 1")).rowCount) {
      if (!process.stdin.isTTY || !process.stdout.isTTY)
        throw Error("Run in a private interactive terminal");
      const rl = createInterface({
        input: process.stdin,
        output: process.stdout,
      });
      try {
        const name = await rl.question("First administrator full name: ");
        const id = await rl.question("School ID: ");
        const code = await bootstrap(name, id);
        process.stdout.write(
          "Record this private one-time display securely: " + code + "\n",
        );
      } finally {
        rl.close();
      }
    }
    server = app.listen(Number(process.env.PORT), "127.0.0.1", () =>
      console.log("Local API ready on loopback port " + process.env.PORT),
    );
    for (const signal of ["SIGINT", "SIGTERM"]) process.once(signal, stop);
  }
} catch (e) {
  await stop();
  throw e;
}
