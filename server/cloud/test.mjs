import EmbeddedPostgres from "embedded-postgres";
import assert from "node:assert/strict";
import { URI } from "otpauth";
for (const key of [
  "RUNTIME_DATABASE_URL",
  "USE_RUNTIME_ROLE",
  "DB_TLS",
  "RENDER",
  "PUBLIC_ORIGIN",
  "ORIGIN_SECRET",
  "READ_ONLY",
  "USER_UPLOAD_MIB_PER_DAY",
  "USER_REQUESTS_PER_DAY",
])
  delete process.env[key];
import { createHmac, randomBytes, scryptSync } from "node:crypto";
import QR from "qrcode";
import jsQR from "jsqr";
import { PNG } from "pngjs";
import { execFileSync, spawn } from "node:child_process";
import { readFileSync, rmSync } from "node:fs";
const ctl = (...args) =>
  execFileSync(
    "node_modules/@embedded-postgres/windows-x64/native/bin/pg_ctl.exe",
    ["-D", ".pgtest" + process.pid, ...args],
    { stdio: "ignore" },
  );
const windows = process.platform === "win32";
const secret = () => randomBytes(32).toString("hex");
const password = secret(),
  port = 25338;
const pg = new EmbeddedPostgres({
  databaseDir: ".pgtest" + process.pid,
  port,
  password,
  user: "postgres",
  persistent: false,
  postgresFlags: ["-h", "127.0.0.1"],
  initdbFlags: ["--encoding=UTF8"],
  onLog: () => {},
});
process.env.DATABASE_URL =
  "postgres://postgres:" + password + "@127.0.0.1:" + port + "/postgres";
process.env.PEPPER = secret();
const previewCode = secret(),
  salt = secret();
process.env.GUEST_CODE_HASH =
  salt +
  ":" +
  scryptSync(previewCode, salt, 64, {
    N: 32768,
    r: 8,
    p: 3,
    maxmem: 67108864,
  }).toString("hex");

import { createRequire } from "node:module";
import { createHash } from "node:crypto";
import { extract } from "./snapshot.mjs";
import { chart, subjects, start, end, year } from "./timetable.mjs";
const require = createRequire(import.meta.url);
const { unstable_dev } = require(
  process.env.CF_MODULES ? process.env.CF_MODULES + "/wrangler" : "wrangler",
);
const {
  pool: source,
  migrate,
  bootstrap,
  template,
} = await import("../main.mjs");
const token = secret(),
  headers = { "content-type": "application/json", authorization: token };
let w;
await pg.initialise();
if (windows)
  ctl(
    "start",
    "-l",
    ".pgtest" + process.pid + "/db.log",
    "-o",
    "-p " + port + " -h 127.0.0.1",
  );
else await pg.start();

try {
  await migrate();
  const adminCode = await bootstrap("Principal", "001");
  const snapshot = await extract(
    source,
    process.env,
    process.env.GUEST_CODE_HASH,
  );
  w = await unstable_dev("cloud/fixture.mjs", {
    config: "cloud/wrangler.toml",
    port: 0,
    local: true,
    persist: false,
    logLevel: "error",
    vars: {
      DATA_KEY: secret(),
      IMPORT_KEY: createHash("sha256").update(token).digest("hex"),
      LOCAL_FIXTURE: token,
    },
    experimental: { disableExperimentalWarning: true },
  });
  const local = "http://127.0.0.1:" + w.port;
  const sendFixture = (path, data) =>
    fetch(local + path, {
      method: "POST",
      headers,
      body: JSON.stringify(data),
    });
  const pool = {
    query: async (sql, values = []) =>
      (
        await sendFixture("/fixture", {
          sql: sql
            .replace("school_preview.", "")
            .replace("now()", "'2000'")
            .replace("select from", "select 1 from")
            .replace("$1", "?"),
          values,
        })
      ).json(),
  };
  assert.equal((await fetch(local + "/healthz")).status, 503);
  assert.equal(
    (await fetch(local + "/import", { method: "POST" })).status,
    404,
  );
  assert.equal((await sendFixture("/verify", snapshot)).status, 200);
  assert.equal((await fetch(local + "/healthz")).status, 503);
  assert.equal((await sendFixture("/import", snapshot)).status, 200);
  assert.equal((await sendFixture("/import", snapshot)).status, 409);
  assert.equal((await fetch(local + "/healthz")).status, 200);
  console.log(
    "PASS PostgreSQL snapshot, SQLite dry run, import, replay denial",
  );
  const request = (data, extra = {}) =>
    fetch(local + "/api/login", {
      method: "POST",
      headers: { "content-type": "application/json", ...extra },
      body: JSON.stringify(data),
    });
  assert.equal(
    (await request({}, { origin: "https://invalid.example" })).status,
    403,
  );
  assert.equal(
    (await request({}, { "content-type": "text/plain" })).status,
    415,
  );
  const big = await request({ junk: "a".repeat(4200) });
  assert.equal(big.status, 413);
  assert.equal(big.headers.get("cache-control"), "no-store");
  assert.equal(big.headers.get("x-frame-options"), "DENY");
  assert.match(
    big.headers.get("content-security-policy"),
    /frame-ancestors 'none'/,
  );
  assert.match(big.headers.get("permissions-policy"), /camera=\(self\)/);
  console.log("PASS request boundaries and headers");
  function client(device = secret(), session = "") {
    const call = async (action, body = {}, error, view) => {
      const r = await fetch("http://127.0.0.1:" + w.port + "/api/" + action, {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "X-Device": device,
          Authorization: session,
          ...(view ? { "X-Preview-Role": view } : {}),
        },
        body: JSON.stringify(body),
      });
      const out = await r.json();
      assert.equal(out.error, error, action + " returned " + out.error);
      if (out.session) session = out.session;
      return out;
    };
    return call;
  }
  const a = client(),
    t = client(),
    s = client(),
    s2 = client(),
    x = client();

  await a("login", { code: adminCode });
  await a("disable", { id: 1 }, "last");
  const demo = client(),
    anotherDemo = client();
  const ticket = await demo("login", { code: previewCode });
  assert.equal(ticket.guest, true);
  await a("state", {}, "forbidden", "admin");
  await demo("state", {}, "forbidden");
  await demo("state", {}, "forbidden", "unknown");
  await client(secret(), ticket.session)("state", {}, "session", "admin");
  for (const view of ["student", "teacher", "admin"]) {
    const state = await demo("state", {}, undefined, view);
    assert.equal(state.me.role, view);
    assert.match(state.me.school_id, /^DEMO-/);
    if (view === "student") {
      assert.equal(state.lessons.length, 7);
      assert.equal(state.grades.length, 1);
      assert.equal(
        (await demo("thread", { peer: 2 }, undefined, view)).messages.length,
        2,
      );
    }
    if (view === "admin") {
      assert.equal(state.accounts.length, 3);
      assert.ok(state.accounts.every((a) => a.school_id.startsWith("DEMO-")));
    }
    for (const action of [
      "account",
      "reissue",
      "reset",
      "delete",
      "grade",
      "attendance",
      "post",
      "send",
      "file",
      "publish",
      "read",
      "catalog",
    ])
      await demo(action, { id: 1 }, "guestReadOnly", view);
  }
  await demo("prefs", { prefs: { lang: "en" } }, undefined, "student");
  assert.equal(
    (await demo("state", {}, undefined, "teacher")).me.prefs.lang,
    "en",
  );
  await anotherDemo("login", { code: previewCode });
  assert.deepEqual(
    (await anotherDemo("state", {}, undefined, "teacher")).me.prefs,
    {},
  );
  await demo("logout", {}, undefined, "admin");
  await demo("state", {}, "session", "student");
  await pool.query("update school_preview.guest_sessions set expires=now()");
  await anotherDemo("state", {}, "session", "admin");
  assert.equal((await a("state")).accounts.length, 1);
  assert.equal((await a("state")).me.name, "Principal");
  console.log(
    "PASS guest role views, data isolation, read-only access, preferences, logout and expiry",
  );
  const add = async (kind, name, props = {}) =>
    (await a("catalog", { kind, name, ...props })).id;
  const year_id = await add("years", "2026"),
    class_id = await add("classes", "Six"),
    subject_id = await add("subjects", "Math"),
    term_id = await add("terms", "Term", { year_id }),
    section_id = await add("sections", "A", { class_id, year_id }),
    other = await add("sections", "B", { class_id, year_id });
  const account = (name, school_id, role, section_id) =>
    a("account", { name, school_id, role, section_id });
  const tom = await account("Tom", "002", "teacher"),
    kid = await account("Sara", "003", "student", section_id),
    outsider = await account("John", "004", "student", other);
  await add("assignments", "", { teacher_id: tom.id, section_id, subject_id });
  await t("login", { code: tom.code });
  await x("login", { code: outsider.code });
  const png = PNG.sync.read(await QR.toBuffer(kid.code, { scale: 8 }));
  const scan = jsQR(new Uint8ClampedArray(png.data), png.width, png.height);
  const [first] = await Promise.all([
    s("login", { code: scan.data }),
    s2("login", { code: kid.code }),
  ]);
  const more = Array.from({ length: 6 }, () => client());
  for (const phone of more) await phone("login", { code: kid.code });
  const deviceCount = async () => {
    const rows = (await a("state")).accounts.filter((row) => row.id === kid.id);
    assert.equal(rows.length, 1);
    return rows[0].device_count;
  };
  assert.equal(await deviceCount(), 8);
  for (const phone of [s, s2, ...more])
    assert.equal((await phone("state")).me.id, kid.id);
  await client(secret(), first.session)("state", {}, "session");
  await s("logout");
  await s("state", {}, "session");
  await s2("state");
  assert.equal(await deviceCount(), 7);
  await s("login", { code: kid.code });
  await s("login", { code: kid.code });
  assert.equal(await deviceCount(), 8);
  await s2("state");
  await a("reset", { id: kid.id });
  for (const phone of [s, s2, ...more]) await phone("state", {}, "session");
  assert.equal(await deviceCount(), 0);
  await s2("login", { code: kid.code });
  console.log(
    "PASS 8 devices, concurrent QR and manual login, session binding, independent logout, admin reset",
  );
  const { scheduleDate: day, tomorrow } = await s2("state");
  await a("catalog", { kind: "calendar", day, school: true, name: "Open" });
  const schedule = {
    section_id,
    class_id,
    year_id,
    month: day.slice(0, 7),
    csv: template + "\n" + day + ",1,Math,002,09:00,10:00",
  };
  assert.deepEqual((await a("preview", schedule)).errors, []);
  await a(
    "publish",
    { ...schedule, csv: schedule.csv + "\n" + day + ",8,Math,,," },
    "csv",
  );
  const oldVersion = (await s2("pulse")).scheduleVersion;
  const otherVersion = (await x("pulse")).scheduleVersion;
  await a("publish", schedule);
  const published = await s2("state");
  const lessons = published.lessons;
  assert.notEqual(published.scheduleVersion, oldVersion);
  assert.equal((await s2("pulse")).scheduleVersion, published.scheduleVersion);
  assert.equal((await x("pulse")).scheduleVersion, otherVersion);
  await a("publish", {
    ...schedule,
    csv: schedule.csv.replace("09:00", "09:15"),
  });
  const corrected = (await s2("pulse")).scheduleVersion;
  assert.notEqual(corrected, published.scheduleVersion);
  assert.equal(lessons.length, 7);
  assert.equal(lessons[0].teacher, "Tom");
  assert.equal(lessons[1].subject_id, null);
  assert.equal((await x("state")).lessons.length, 0);
  await a("catalog", { kind: "calendar", day, school: false, name: "عطلة" });
  assert.notEqual((await s2("pulse")).scheduleVersion, corrected);
  assert.equal((await s2("state")).calendar.school, false);
  await a("catalog", { kind: "calendar", day, school: true, name: "Open" });
  assert.equal(
    (await a("monthly", { id: (await a("state")).schedules[0].id })).rows
      .length,
    1,
  );
  console.log(
    "PASS timetable preview, validation, 7 slots and section isolation",
  );
  const post = {
    title: "Title",
    body: "Text",
    files: [
      {
        name: "test.png",
        data: (await QR.toBuffer("file")).toString("base64"),
      },
    ],
  };
  const homework = {
    ...post,
    audience: "homework",
    section_id,
    subject_id,
    due: day,
  };
  await t("post", { ...homework, section_id: other }, "forbidden");
  await s2("post", homework, "forbidden");
  await t("state");
  await x("state");
  await pool.query(
    "update usage_daily set upload_bytes=62914560 where uid=$1",
    [tom.id],
  );
  await t("post", homework, "quota");
  await pool.query("update usage_daily set upload_bytes=0 where uid=$1", [
    tom.id,
  ]);
  await pool.query("update usage_daily set requests=30000 where uid=$1", [
    outsider.id,
  ]);
  await x("state", {}, "quota");
  await pool.query("update usage_daily set requests=0 where uid=$1", [
    outsider.id,
  ]);
  console.log("PASS API and upload quota boundaries");
  await t(
    "post",
    { ...homework, files: [{ name: "x.png", data: "YQ==" }] },
    "file",
  );
  await t("post", homework);
  const hw = (await s2("state")).posts[0];
  assert.equal((await x("state")).posts.length, 0);
  await s2("read", { id: hw.id, done: true });
  assert.ok((await s2("state")).posts[0].done);
  await s2("file", { id: hw.files[0].id });
  await x("file", { id: hw.files[0].id }, "forbidden");
  const grade = {
    term_id,
    student_id: kid.id,
    section_id,
    subject_id,
    name: "Quiz",
    day,
    score: 9,
    maximum: 10,
  };
  await t("grade", { ...grade, score: 11 }, "score");
  await t("grade", grade);
  const g = (await s2("state")).grades[0];
  assert.equal(+g.score, 9);
  await t("grade", { ...grade, id: g.id, score: 10 });
  assert.equal((await x("state")).grades.length, 0);
  assert.equal(+(await t("state")).grades[0].score, 10);
  await s2("grade", grade, "forbidden");
  await t("grade", { ...grade, student_id: outsider.id }, "forbidden");
  await s2("account", {}, "forbidden");
  console.log(
    "PASS homework, receipts, file permissions, grades and direct authorization",
  );
  for (const [sender, id] of [
    [t, tom.id],
    [a, 1],
  ]) {
    await sender("send", { peer: kid.id, body: "Hello" });
    assert.equal((await s2("pulse")).counts[0].n, 1);
    assert.equal((await s2("thread", { peer: id })).messages[0].body, "Hello");
    await s2("send", { peer: id, body: "Reply" });
    assert.equal(
      (await sender("thread", { peer: kid.id })).messages[1].body,
      "Reply",
    );
    await x("thread", { peer: id }, "forbidden");
  }
  await a("post", { ...post, audience: "teachers" });
  const priv = (await t("state")).posts[0];
  await s2("read", { id: priv.id }, "forbidden");
  await s2("file", { id: priv.files[0].id }, "forbidden");
  await t("post", { ...post, audience: "teachers" }, "forbidden");
  await t("post", { ...post, audience: "all" });
  assert.deepEqual(
    (await s2("state")).posts.map((p) => p.audience),
    ["all", "homework"],
  );
  console.log(
    "PASS private conversations, unread and school vs teacher audiences",
  );
  // Keep this history record separate from the coverage test for today.
  const mark = { student_id: kid.id, section_id, day: tomorrow, status: "absent" };
  await t("attendance", mark);
  await a("attendance", { ...mark, status: "late" });
  await t("attendance", { ...mark, section_id: other }, "forbidden");
  const history = {
    from: mark.day,
    to: mark.day,
    section_id,
    status: "late",
    student_id: kid.id,
  };
  const records = (await a("history", history)).records;
  assert.equal(records.length, 1);
  assert.equal(records[0].editor_name, "Principal");
  assert.equal(
    (
      await pool.query(
        "select from audit where action in ('grade','attendance')",
      )
    ).rowCount,
    4,
  );
  await s2("prefs", { prefs: { lang: "en", theme: "dark", sound: true } });
  assert.equal((await s2("state")).me.prefs.theme, "dark");
  if (process.argv.includes("--flutter")) {
    const second = await account("Manager", "009", "admin");
    const child = spawn(
      windows ? "cmd.exe" : "flutter",
      [
        ...(windows ? ["/d", "/c", "flutter.bat"] : []),
        "test",
        "--no-pub",
        "--dart-define=API_URL=http://127.0.0.1:" + w.port,
        "test_live/client.dart",
      ],
      {
        cwd: "../mobile",
        windowsHide: true,
        stdio: "inherit",
        env: { ...process.env, SCHOOL_TEST_CODE: second.code },
      },
    );
    await new Promise((resolve, reject) => {
      child.on("error", reject);
      child.on("exit", (code) =>
        code ? reject(Error("Flutter failed")) : resolve(),
      );
    });
  }
  const today = (await a("state")).today;
  await t("attendance", { ...mark, day: today, status: "absent" });
  const overview = await a("state");
  assert.deepEqual(overview.coverage, { recorded: 1, absent: 1, missing: 1 });
  assert.equal(overview.activity[0].action, "attendance");
  assert.deepEqual(Object.keys(overview.activity[0]).sort(), [
    "action",
    "created",
    "name",
  ]);
  for (const nonAdmin of [t, s2]) {
    const data = await nonAdmin("state");
    assert.ok(!("coverage" in data || "activity" in data));
  }
  console.log(
    "PASS admin-only attendance coverage and restricted activity fields",
  );
  await s("login", { code: kid.code });
  const exported = await s("export", { id: outsider.id });
  assert.equal(exported.profile.id, kid.id);
  assert.equal(exported.grades.length, 1);
  assert(!("hash" in exported.profile));

  await s("mfaStart", { code: kid.code }, "forbidden");
  await a("disable", { id: kid.id });
  await s("state", {}, "session");
  await s2("state", {}, "session");
  await a("activate", { id: kid.id });
  await s2("login", { code: kid.code });
  await s("login", { code: kid.code });
  await a("delete", { id: kid.id, confirm: true });
  await s("state", {}, "session");
  await s2("state", {}, "session");
  await s2("login", { code: kid.code }, "credentials");
  await a("withdraw", { id: priv.id });
  await t("file", { id: priv.files[0].id }, "forbidden");
  await a("reissue", { id: tom.id, code: "weak" }, "weak");
  const t2 = client();
  await t2("login", { code: tom.code });
  await t("state");
  const changed = await a("reissue", { id: tom.id });
  await t2("state", {}, "session");
  await t("state", {}, "session");
  await t("login", { code: tom.code }, "credentials");
  await t("login", { code: changed.code });
  assert.equal((await a("history", history)).records.length, 1);
  const second = client();
  await second("login", { code: adminCode });
  await a("mfaStart", { code: secret() }, "credentials");
  const { uri } = await a("mfaStart", { code: adminCode });
  const otp = URI.parse(uri);
  const nextStep = () => otp.generate({ timestamp: Date.now() + 30000 });
  const past = otp.generate({ timestamp: Date.now() - 30000 });
  await second("mfaEnable", { otp: past }, "forbidden");
  await a("mfaEnable", { otp: past });
  await second("state", {}, "session");
  assert.equal((await a("state")).me.mfa, true);
  await second("login", { code: adminCode }, "otpRequired");
  await second("login", { code: adminCode, otp: past }, "otpInvalid");
  await second("login", { code: adminCode, otp: otp.generate() });
  await second("mfaDisable", { code: adminCode, otp: nextStep() });
  assert.equal((await second("state")).me.mfa, false);
  console.log(
    "PASS admin TOTP enrollment, revocation, replay rejection, sign-in, disable",
  );
  for (let pass = 0; pass < 2; pass++)
    assert.ok((await pool.query("install timetable")).ok);
  await a("login", { code: adminCode });
  const roster = await a("state");
  assert.equal(roster.schedules.length, 109); // 108 new plus original CSV
  const student = client();
  const checkSchedule = (state, week) => {
    const day = state.scheduleDate;
    const inYear = day >= start.slice(0, 7) + "-01" && day <= end;
    const row = (day >= start && week[new Date(day).getUTCDay()]) || "-------";
    assert.deepEqual(
      state.lessons.map(
        (l) => state.subjects.find((s) => s.id === l.subject_id)?.name ?? null,
      ),
      inYear ? [...row].map((k) => subjects[k] ?? null) : [],
    );
    assert.ok(state.lessons.every((l) => l.teacher == null));
  };
  for (const [grade, track, ...week] of chart) {
    const sec = roster.sections.find(
      (s) =>
        s.name === track &&
        s.class_id === roster.classes.find((c) => c.name === grade).id &&
        s.year_id === roster.years.find((y) => y.name === year).id,
    );
    const who = await account("Pupil", "CH-" + sec.id, "student", sec.id);
    await student("login", { code: who.code });
    const state = await student("state", { section_id: other });
    assert.equal(state.me.section_id, sec.id);
    assert.ok(!("guestWeeks" in state));
    checkSchedule(state, week);
    const october = roster.schedules.find(
      (m) => m.section_id === sec.id && m.month === "2026-10-01",
    );
    await student("monthly", { id: october.id }, "forbidden");
    const { rows } = await a("monthly", { id: october.id });
    for (const [i, pattern] of week.entries()) {
      const lessons = rows.filter((r) => r.day === "2026-10-0" + (4 + i));
      assert.equal(lessons.length, pattern.replaceAll("-", "").length);
      for (const l of lessons)
        assert.equal(
          roster.subjects.find((s) => s.id === l.subject_id).name,
          subjects[pattern[l.slot - 1]],
        );
    }
  }
  const previewStudent = client();
  await previewStudent("login", { code: previewCode });
  const sample = await previewStudent("state", {}, undefined, "student");
  const fourth = chart.find(
    ([grade, track]) => grade === "الرابع الإعدادي" && track === "أجنبي",
  );
  checkSchedule(sample, fourth.slice(2));
  assert.deepEqual(
    sample.classes.map((c) => c.name),
    [fourth[0]],
  );
  assert.deepEqual(
    sample.sections.map((s) => s.name),
    [fourth[1]],
  );
  assert.equal(sample.me.section_id, sample.sections[0].id);
  assert.ok(!("guestWeeks" in sample));
  const forced = await previewStudent(
    "state",
    { section_id: -1, day: "2026-10-04" },
    undefined,
    "student",
  );
  assert.deepEqual(forced.lessons, sample.lessons);
  assert.equal(forced.me.section_id, sample.me.section_id);
  assert.equal(forced.grades[0].section_id, sample.me.section_id);
  assert.equal(
    forced.posts.find((p) => p.audience === "homework").section_id,
    sample.me.section_id,
  );
  await previewStudent("monthly", { id: 2 }, "forbidden", "student");
  for (const view of ["teacher", "admin"]) {
    const data = await previewStudent("state", {}, undefined, view);
    assert.deepEqual(data.sections, sample.sections);
    assert.ok(
      data.assignments.every((a) => a.section_id === sample.me.section_id),
    );
    if (view === "admin") {
      assert.equal(data.schedules.length, 9);
      assert.ok(
        data.schedules.every((m) => m.section_id === sample.me.section_id),
      );
      const october = data.schedules.find((m) => m.month === "2026-10-01");
      const { rows } = await previewStudent(
        "monthly",
        { id: october.id },
        undefined,
        view,
      );
      assert.deepEqual(
        rows
          .filter((r) => r.day === "2026-10-04")
          .map((l) => data.subjects.find((s) => s.id === l.subject_id).name),
        [...fourth[2]].map((k) => subjects[k]),
      );
      await previewStudent("monthly", { id: 2 }, "forbidden", view);
    }
  }
  console.log(
    "PASS guest locked to fourth preparatory English, profile and linked records, no schedule selector",
  );
  console.log(
    "PASS 12 student logins, daily schedule by section, full first week, preview school and import replay",
  );
  await pool.query("update attempts set n=25");
  await t("login", { code: changed.code }, "limit");
  console.log("PASS moderation, replacement, rate limits, record retention");
  console.log(
    "PASS attendance corrections, filters, audit, preferences, disable, activate, delete",
  );
} finally {
  if (w) await w.stop();
  await source.end();
  if (windows) {
    ctl("stop");
    rmSync(".pgtest" + process.pid, { recursive: true });
  } else await pg.stop();
}

process.exit(0);
