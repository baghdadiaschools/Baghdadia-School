import express from "express";
import { guard, event, safeFile, throttle, timeouts } from "./guard.mjs";
import { enroll, verifyFactor } from "./factor.mjs";
import helmet from "helmet";
import pg from "pg";
import { parse } from "csv-parse/sync";
import { randomBytes, scrypt, createHmac, timingSafeEqual } from "node:crypto";
import { promisify } from "node:util";
import { readFileSync } from "node:fs";
import { pathToFileURL } from "node:url";
const { DATABASE_URL, PEPPER, SCHOOL_TZ = "Asia/Baghdad" } = process.env;
if (!DATABASE_URL || !PEPPER || PEPPER.length < 32)
  throw Error("Configure DATABASE_URL and PEPPER");
pg.types.setTypeParser(1082, (x) => x);
function connect(connectionString, max) {
  const tls = process.env.DB_TLS === "verify-full";
  if (
    tls &&
    [...new URL(connectionString).searchParams.keys()].some((k) =>
      /^ssl/i.test(k),
    )
  )
    throw Error("Configure TLS in DB_TLS only");
  return new pg.Pool({
    connectionString,
    max,
    connectionTimeoutMillis: 5000,
    idle_in_transaction_session_timeout: 20000,
    statement_timeout: 15000,
    ...(tls
      ? {
          ssl: {
            rejectUnauthorized: true,
            ...(process.env.DB_CA_FILE
              ? { ca: readFileSync(process.env.DB_CA_FILE) }
              : {}),
          },
        }
      : {}),
  });
}
export const pool = connect(
  DATABASE_URL,
  process.env.RUNTIME_DATABASE_URL ? 2 : 8,
);
export const runtime = process.env.RUNTIME_DATABASE_URL
  ? connect(process.env.RUNTIME_DATABASE_URL, 8)
  : pool;
if (runtime !== pool)
  runtime.on("error", () => event("runtime_database_error"));
const dailyLimit = Number(process.env.USER_REQUESTS_PER_DAY || 30000);
const uploadLimit = Number(process.env.USER_UPLOAD_MIB_PER_DAY || 60) * 1048576;
if (![dailyLimit, uploadLimit].every((n) => Number.isSafeInteger(n) && n >= 0))
  throw Error("Invalid usage caps");
export const app = express();
if (process.env.TRUST_LOCAL_PROXY === "1") app.set("trust proxy", "loopback");
pool.on("error", () => console.error("Database connection lost"));
app.use(
  helmet({
    frameguard: { action: "deny" },
    referrerPolicy: { policy: "no-referrer" },
    contentSecurityPolicy: {
      directives: {
        "script-src": ["'self'", "'wasm-unsafe-eval'"],
        "frame-ancestors": ["'none'"],
        "form-action": ["'self'"],
        "object-src": ["'none'"],
        "worker-src": ["'self'", "blob:"],
        "connect-src": ["'self'", "blob:", "https://fonts.gstatic.com"],
        "media-src": ["'self'", "blob:"],
        "font-src": ["'self'", "data:", "https://fonts.gstatic.com"],
        "img-src": ["'self'", "data:", "blob:"],
        "upgrade-insecure-requests": process.env.RENDER === "true" ? [] : null,
      },
    },
  }),
  guard,
);
const digest = (x) => createHmac("sha256", PEPPER).update(x).digest("hex");
// Reject large bodies before buffering them. Re-authorize in the transaction.
app.locals.uploadAllowed = async (req, action) => {
  return (
    (
      await runtime.query(
        `select 1 from accounts a join sessions s on a.id=s.uid
    where s.token=$1 and s.proof=$2 and s.expires>now() and a.active and not a.deleted
    and (a.role='admin' or (a.role='teacher' and $3='post'))`,
        [
          digest("session" + req.get("Authorization")),
          digest("device" + req.get("X-Device")),
          action,
        ],
      )
    ).rowCount > 0
  );
};
const random = () => randomBytes(32).toString("hex");
// Salted scrypt verifier for the sample school only. No guest login creates
// an account, device or session in the live school's tables.
export const guestVerifier =
  process.env.GUEST_CODE_HASH ??
  "c65db61554d9078ef090842b039ab7a4ab5a39cc34da6367cc7f07cea0e3b287:3d2bc5c05a43c3af73d76eced6a2542afbd1cc7f37b44618c6509c07ff9f45eaf0e0c7e65c47b0d82ada70d77786eecdd671871029e0de4f5dcd17caadd5465b";
const guestEnabled = /^[a-f0-9]{64}:[a-f0-9]{128}$/.test(guestVerifier);
const guestReads = new Set([
  "state",
  "pulse",
  "thread",
  "monthly",
  "history",
  "preview",
]);
function check(ok, key = "invalid", status = 400) {
  if (!ok) throw Object.assign(Error(key), { key, status });
}
function allow(ok) {
  check(ok, "forbidden", 403);
}
function str(x, max = 150) {
  check(
    typeof x === "string" && x.trim() && x.length <= max && !x.includes("\0"),
  );
  return x.trim();
}
function date(x) {
  check(
    typeof x === "string" &&
      /^\d{4}-\d\d-\d\d$/.test(x) &&
      !isNaN(Date.parse(x)) &&
      new Date(x).toISOString().slice(0, 10) === x,
  );
  return x;
}
let hashing = 0;
async function hash(code, salt = random()) {
  check(hashing < 4, "limit", 429);
  hashing++;
  try {
    return (
      salt +
      ":" +
      (
        await promisify(scrypt)(code, salt, 64, {
          N: 32768,
          r: 8,
          p: 3,
          maxmem: 67108864,
        })
      ).toString("hex")
    );
  } finally {
    hashing--;
  }
}
async function issue(custom) {
  const code = custom || randomBytes(15).toString("base64url");
  if (custom)
    check(
      typeof custom === "string" &&
        /^(?=.*[A-Za-z])(?=.*\d)[A-Za-z0-9_-]{16,64}$/.test(custom),
      "weak",
    );
  return { code, lookup: digest("code" + code), hash: await hash(code) };
}
export async function migrate() {
  const db = await pool.connect();
  try {
    await db.query("begin");
    await db.query("select pg_advisory_xact_lock(987322)");
    await db.query(
      "create table if not exists migrations(version int primary key)",
    );
    const script = (n) =>
      readFileSync(new URL(`00${n}.sql`, import.meta.url), "utf8");
    for (const version of [1, 2, 3, 4]) {
      const applied = await db.query(
        "select 1 from migrations where version=$1",
        [version],
      );
      if (applied.rowCount) continue;
      if (version === 3) {
        await db.query("create schema school_preview");
        await db.query("set local search_path = school_preview");
        for (const n of [1, 2, 3]) await db.query(script(n));
        await db.query("set local search_path to default");
      } else await db.query(script(version));
      await db.query("insert into migrations values($1)", [version]);
    }
    await db.query("commit");
  } catch (error) {
    await db.query("rollback");
    throw error;
  } finally {
    db.release();
  }
}
export async function bootstrap(name, id, generated) {
  const c = generated
    ? {
        code: generated,
        lookup: digest("code" + generated),
        hash: await hash(generated),
      }
    : await issue();
  const r = await pool.query(
    "insert into accounts(name,school_id,role,lookup,hash) select $1,$2,'admin',$3,$4 where not exists(select from accounts) returning id",
    [str(name), str(id), c.lookup, c.hash],
  );
  check(r.rowCount);
  return c.code;
}
const catalogs = {
  classes: [],
  subjects: [],
  years: [],
  sections: ["year_id", "class_id"],
  terms: ["year_id"],
  assignments: ["teacher_id", "section_id", "subject_id"],
};
const prefKeys = {
  lang: ["ar", "en"],
  theme: ["system", "light", "dark"],
  motion: ["system", "full", "reduced"],
  volume: null,
  sound: [],
  haptic: [],
  messages: [],
  homework: [],
  announcements: [],
};
export const template = "date,lesson,subject,teacher_id,start,end";
function timetable(csv, month, subjects, teachers) {
  let data;
  try {
    data = parse(str(csv, 100000), {
      bom: true,
      trim: true,
      skip_empty_lines: true,
      relax_column_count: true,
    });
  } catch {
    check(false, "csv");
  }
  check(
    data.shift()?.join(",") === template &&
      data.length > 0 &&
      data.length <= 217,
    "csv",
  );
  const used = new Set(),
    errors = [],
    rows = [];
  for (const [i, line] of data.entries()) {
    const [day, n, s, t, start, end] = line;
    const subject = subjects.find((a) => a.name === s),
      teacher = teachers.find(
        (a) => a.school_id === t && a.subject_id === subject?.id,
      );
    try {
      check(
        line.length === 6 &&
          date(day).slice(0, 7) === month &&
          /^[1-7]$/.test(n) &&
          !used.has(day + n) &&
          subject &&
          (!t || teacher),
      );
      for (const v of [start, end])
        check(!v || /^([01]\d|2[0-3]):[0-5]\d$/.test(v));
      check(!start || !end || end > start);
      used.add(day + n);
      rows.push({
        day,
        slot: +n,
        subject_id: subject.id,
        teacher_id: teacher?.teacher_id ?? null,
        start_time: start || null,
        end_time: end || null,
      });
    } catch {
      errors.push(i + 2);
    }
  }
  return { errors, rows };
}
app.post("/api/:action", async (req, res) => {
  res.set("Cache-Control", "no-store");
  const action = req.params.action,
    b = req.body || {},
    device = req.get("X-Device") || "",
    token = digest("session" + (req.get("Authorization") || ""));
  check(typeof b === "object" && !Array.isArray(b));
  if (action === "login") {
    const r = await runtime.query(
      "insert into attempts values($1,1,now()+interval '5 minutes') on conflict(key) do update set n=case when attempts.until_at<now() then 1 else attempts.n+1 end,until_at=case when attempts.until_at<now() then excluded.until_at else attempts.until_at end returning n",
      [digest(req.clientAddress)],
    );
    check(r.rows[0].n <= 25, "limit", 429);
  }
  const db = await runtime.connect();
  const q = async (sql, ...args) => (await db.query(sql, args)).rows;
  const one = async (...a) => (await q(...a))[0];
  try {
    await q("begin");
    if (process.env.USE_RUNTIME_ROLE === "1")
      await q("set local role baghdadia_runtime");
    await q("set local lock_timeout='8s'");
    check(/^[a-f0-9]{64}$/.test(device), "session", 401);
    const proof = digest("device" + device);
    async function run() {
      if (action === "login") {
        const code = str(b.code, 100);
        const u = await one(
          "select id,role,hash from accounts where lookup=$1 and active and not deleted for update",
          digest("code" + code),
        );
        const verifier = u?.hash ?? (guestEnabled ? guestVerifier : null);
        const actual = await hash(code, verifier?.split(":")[0]);
        check(
          verifier &&
            timingSafeEqual(Buffer.from(actual), Buffer.from(verifier)),
          "credentials",
          401,
        );
        if (u?.role === "admin") {
          const factor = await one(
            "select * from second_factors where uid=$1 and pending_session is null for update",
            u.id,
          );
          if (factor) {
            check(b.otp, "otpRequired", 401);
            await verifyFactor(q, factor, b.otp, check);
          }
        }
        await q(
          "update attempts set n=greatest(n-1,0) where key=$1",
          digest(req.clientAddress),
        );
        if (!u) {
          const session = "guest_" + random();
          await q("set local search_path = school_preview");
          await q("delete from guest_sessions where expires<=now()");
          await q(
            "insert into guest_sessions(token,proof) values($1,$2)",
            digest("session" + session),
            proof,
          );
          const { today } = await one(
            "select (now() at time zone $1)::date as today",
            SCHOOL_TZ,
          );
          // Keep relative dates useful without creating real timetable entries.
          if (
            await one(
              "update attendance set day=$1 where day<>$1 returning day",
              today,
            )
          ) {
            await q("update grades set day=$1", today);
            await q(
              "update posts set due=$1::date+1 where audience='homework'",
              today,
            );
            await q(
              "update schedules set month=date_trunc('month',$1::date+1)::date",
              today,
            );
            await q("update lessons set day=$1::date+1", today);
          }
          return { session, guest: true };
        }
        // Retire expired or logged-out devices without affecting other logins.
        await q(
          `delete from devices d where d.uid=$1 and not exists
            (select 1 from sessions s where s.uid=d.uid and s.proof=d.proof and s.expires>now())`,
          u.id,
        );
        await q(
          "insert into devices(uid,proof) values($1,$2) on conflict (uid,proof) do nothing",
          u.id,
          proof,
        );
        const session = random();
        await q(
          `insert into sessions(token,uid,proof) values($1,$2,$3)
           on conflict (uid,proof) do update set token=excluded.token, expires=excluded.expires`,
          digest("session" + session),
          u.id,
          proof,
        );
        return { session };
      }
      const guest = (req.get("Authorization") || "").startsWith("guest_");
      const view = req.get("X-Preview-Role");
      let me;
      if (guest) {
        // No public fallback. A missing sample relation must fail closed.
        if (guestReads.has(action)) await q("set transaction read only");
        await q("set local search_path = school_preview");
        check(guestEnabled, "session", 401);
        check(["student", "teacher", "admin"].includes(view), "forbidden", 403);
        me = await one(
          `select a.id,a.name,a.school_id,a.role,a.section_id,g.prefs,g.created as enrolled
             from guest_sessions g cross join accounts a
            where g.token=$1 and g.proof=$2 and g.expires>now() and a.role=$3`,
          token,
          proof,
          view,
        );
        check(me, "session", 401);
        check(throttle("preview:" + token, 100), "limit", 429);
        if (action === "logout") {
          await q("delete from guest_sessions where token=$1", token);
          return {};
        }
        check(
          guestReads.has(action) || action === "prefs",
          "guestReadOnly",
          403,
        );
      } else {
        allow(!view);
        if (
          [
            "account",
            "reset",
            "disable",
            "delete",
            "activate",
            "reissue",
            "catalog",
            "remove",
          ].includes(action)
        )
          await q("select pg_advisory_xact_lock(987321)");
        me = await one(
          `select a.id,name,school_id,role,section_id,prefs,d.enrolled
           from accounts a join devices d on d.uid=a.id
           join sessions s on s.uid=d.uid and s.proof=d.proof
          where s.token=$1 and s.proof=$2 and active and not deleted and expires>now()
          for ${["prefs", "mfaStart", "mfaEnable", "mfaDisable"].includes(action) ? "update" : "share"} of a,d,s`,
          token,
          proof,
        );
        check(me, "session", 401);
        await q(
          "select set_config('school.uid',$1,true),set_config('school.role',$2,true)",
          String(me.id),
          me.role,
        );
        if (action !== "logout") {
          check(throttle("user:" + me.id, 180), "limit", 429);
          if (
            [
              "post",
              "publish",
              "preview",
              "history",
              "file",
              "account",
              "reissue",
              "export",
            ].includes(action)
          )
            check(throttle("heavyUser:" + me.id, 45), "limit", 429);
          const used = await one(
            `insert into usage_daily(uid,day,requests) values($1,(now() at time zone 'UTC')::date,1)
            on conflict(uid,day) do update set requests=usage_daily.requests+1 returning requests`,
            me.id,
          );
          check(used.requests <= dailyLimit, "quota", 429);
        }
      }
      const { id: uid, role, section_id: sec } = me,
        admin = role === "admin",
        teacher = role === "teacher",
        student = role === "student";
      const audit = (target, detail = null) =>
        q(
          "insert into audit(actor,action,target,detail) values($1,$2,$3,$4)",
          uid,
          action,
          String(target),
          detail,
        );
      if (action === "export") {
        check(throttle("export:" + uid, 2), "limit", 429);
        await audit(uid);
        return {
          profile: me,
          grades: await q(
            "select subject_id,term_id,name,score,maximum,day,feedback from grades where student_id=$1",
            uid,
          ),
          attendance: await q(
            "select day,status,section_id from attendance where student_id=$1",
            uid,
          ),
          messages: await q(
            "select body,created from messages where sender=$1 order by id",
            uid,
          ),
          publications: await q(
            "select title,body,created,due from posts where author=$1",
            uid,
          ),
        };
      }
      if (["mfaStart", "mfaEnable", "mfaDisable"].includes(action)) {
        allow(admin);
        check(throttle("factor:" + uid, 8), "limit", 429);
        const factor = await one(
          "select * from second_factors where uid=$1 for update",
          uid,
        );
        if (action !== "mfaEnable") {
          const { hash: stored } = await one(
            "select hash from accounts where id=$1",
            uid,
          );
          check(
            timingSafeEqual(
              Buffer.from(stored),
              Buffer.from(await hash(str(b.code, 100), stored.split(":")[0])),
            ),
            "credentials",
            401,
          );
        }
        if (action === "mfaStart") {
          allow(!factor || factor.pending_session);
          const { encrypted, uri } = enroll(uid);
          await q(
            `insert into second_factors(uid,encrypted,pending_session,expires) values($1,$2,$3,now()+interval '10 minutes')
            on conflict(uid) do update set encrypted=$2,pending_session=$3,expires=excluded.expires`,
            uid,
            encrypted,
            token,
          );
          await audit(uid);
          return { uri };
        }
        if (action === "mfaEnable")
          allow(
            factor?.pending_session === token && factor.expires > new Date(),
          );
        else allow(factor && factor.pending_session === null);
        await verifyFactor(q, factor, b.otp, check);
        if (action === "mfaDisable")
          await q("delete from second_factors where uid=$1", uid);
        await q("delete from sessions where uid=$1 and token<>$2", uid, token);
        await audit(uid);
        return {};
      }
      const assigned = (section, subject = null) =>
        one(
          "select from assignments where teacher_id=$1 and section_id=$2 and ($3::int is null or subject_id=$3)",
          uid,
          section,
          subject,
        );
      const people = () =>
        q(
          `select distinct a.id,a.name,a.role,a.section_id,${student ? "null" : "a.school_id"} as school_id from accounts a where active and not deleted and id<>$1 and (
 ($2 and a.role in ('student','teacher')) or
 ($3 and a.role='student' and exists(select from assignments x where x.teacher_id=$1 and x.section_id=a.section_id)) or
 ($4 and a.role='teacher' and exists(select from assignments x where x.teacher_id=a.id and x.section_id=$5)) or
 (a.role='admin' and exists(select from conversations where lo=least(a.id,$1) and hi=greatest(a.id,$1)))) order by name`,
          uid,
          admin,
          teacher,
          student,
          sec,
        );
      const visible = `not p.withdrawn and (p.audience='all' or (p.audience='teachers' and $1) or (p.audience='homework' and ((p.section_id=$2 and $3) or (p.author=$4 and $5 and exists(select from assignments x where x.teacher_id=$4 and x.section_id=p.section_id and x.subject_id=p.subject_id)))))`;
      const args = [!student, sec, student, uid, teacher];
      async function attach(post, schedule) {
        if (!b.files) return;
        check(Array.isArray(b.files) && b.files.length <= 3);
        for (const f of b.files) {
          check(f && typeof f === "object", "file");
          const name = str(f.name),
            ext = name.split(".").pop().toLowerCase(),
            sig = new Map([
              ["png", "89504e470d0a1a0a"],
              ["pdf", "255044462d"],
              ["jpg", "ffd8ff"],
              ["jpeg", "ffd8ff"],
            ]).get(ext);
          check(
            !/[\\/\x00-\x1f]/.test(name) && sig && typeof f.data === "string",
            "file",
          );
          const data = Buffer.from(f.data, "base64");
          check(
            data.length <= 3145728 &&
              data.subarray(0, sig.length / 2).toString("hex") === sig &&
              safeFile(name, data, f.data, ext),
            "file",
          );
          check(
            await one(
              "update usage_daily set upload_bytes=upload_bytes+$2 where uid=$1 and day=(now() at time zone 'UTC')::date and upload_bytes+$2<=$3 returning uid",
              uid,
              data.length,
              uploadLimit,
            ),
            "quota",
            429,
          );
          await q(
            "insert into files(post_id,schedule_id,name,data) values($1,$2,$3,$4)",
            post,
            schedule,
            name,
            data,
          );
        }
      }
      if (action === "logout") {
        await q("delete from sessions where token=$1", token);
        return {};
      }
      if (action === "prefs") {
        const p = b.prefs;
        check(p && typeof p === "object" && !Array.isArray(p));
        for (const [k, v] of Object.entries(p))
          check(
            Object.hasOwn(prefKeys, k) &&
              (k === "volume"
                ? typeof v === "number" && v >= 0 && v <= 1
                : prefKeys[k].length
                  ? prefKeys[k].includes(v)
                  : typeof v === "boolean"),
          );
        if (guest)
          return one(
            "update guest_sessions set prefs=prefs||$1::jsonb where token=$2 returning prefs",
            p,
            token,
          );
        return one(
          "update accounts set prefs=prefs||$1::jsonb where id=$2 returning prefs",
          p,
          uid,
        );
      }
      const dates = async () =>
        one(
          "select (now() at time zone $1)::date as today,(now() at time zone $1)::date+1 as tomorrow",
          SCHOOL_TZ,
        );
      const counts = () =>
        q(
          "select sender,count(*)::int as n,max(id) as latest from messages where (lo=$1 or hi=$1) and sender<>$1 and not seen group by sender",
          uid,
        );
      if (action === "pulse")
        return {
          counts: await counts(),
          ...(await dates()),
          latest: (
            await one(
              "select max(id) as id from posts p where " + visible,
              ...args,
            )
          ).id,
        };
      if (action === "state") {
        const state = {
          me,
          ...(await dates()),
          people: await people(),
          counts: await counts(),
        };
        for (const key of Object.keys(catalogs))
          state[key] = await q(
            "select * from " +
              key +
              (key === "assignments" && !admin ? " where teacher_id=$1" : "") +
              " order by id",
            ...(key === "assignments" && !admin ? [uid] : []),
          );
        if (admin) {
          if (!guest)
            me.mfa = !!(await one(
              "select 1 from second_factors where uid=$1 and pending_session is null",
              uid,
            ));
          // Only the active student roster contributes to today's coverage.
          state.coverage = await one(
            `select count(h.student_id)::int as recorded,
                    count(*) filter (where h.student_id is null)::int as missing,
                    count(*) filter (where h.status='absent')::int as absent
               from accounts a left join attendance h on h.student_id=a.id and h.day=$1
              where a.role='student' and a.active and not a.deleted`,
            state.today,
          );
          state.activity = await q(
            `select a.name, l.action, l.created from audit l
              join accounts a on a.id=l.actor
              where l.action in ('account','disable','activate','reset','reissue','delete',
                'grade','attendance','catalog','remove','post','withdraw','publish')
              order by l.id desc limit 5`,
          );
          state.accounts = await q(
            `select a.id,name,role,school_id,section_id,active,count(s.token)::int as device_count
               from accounts a left join sessions s on s.uid=a.id and s.expires>now()
              where not deleted group by a.id order by name`,
          );
          state.calendar = await q("select * from calendar order by day");
          state.schedules = await q(
            "select * from schedules order by month desc",
          );
        }
        if (student) {
          const day = state.tomorrow;
          state.calendar = (await one(
            "select * from calendar where day=$1",
            day,
          )) || { school: ![5, 6].includes(new Date(day).getUTCDay()) };
          const sched = await one(
            "select id from schedules where section_id=$1 and month=date_trunc('month',$2::date)::date",
            sec,
            day,
          );
          state.lessons = sched
            ? await q(
                "select n as slot,l.subject_id,a.name as teacher,l.start_time,l.end_time from generate_series(1,7) n left join lessons l on l.slot=n and l.day=$1 and l.schedule_id=$2 left join accounts a on a.id=l.teacher_id order by n",
                day,
                sched.id,
              )
            : [];
          state.references = sched
            ? await q(
                "select id,name from files where schedule_id=$1",
                sched.id,
              )
            : [];
        }
        state.posts = await q(
          `select p.*,a.name as writer,a.role as writer_role,r.uid is not null as read,r.done, coalesce((select json_agg(json_build_object('id',id,'name',name)) from files where post_id=p.id),'[]') as files from posts p join accounts a on a.id=p.author left join receipts r on r.uid=$4 and r.post_id=p.id where ${visible} order by p.id desc`,
          ...args,
        );
        state.grades = student
          ? await q(
              "select * from grades where student_id=$1 order by day desc",
              uid,
            )
          : teacher
            ? await q(
                "select g.* from grades g join assignments x using(section_id,subject_id) join accounts a on a.id=g.student_id and a.section_id=g.section_id where x.teacher_id=$1 order by day desc",
                uid,
              )
            : [];
        return state;
      }
      if (action === "file") {
        const f = await one(
          `select f.name,encode(f.data,'base64') as data from files f left join posts p on p.id=f.post_id left join schedules s on s.id=f.schedule_id where f.id=$6 and ((p.id is not null and ${visible}) or (s.id is not null and ($7 or s.section_id=$2)))`,
          ...args,
          b.id,
          admin,
        );
        allow(f);
        return f;
      }
      if (["thread", "send"].includes(action)) {
        const peer = b.peer;
        allow((await people()).some((p) => p.id === peer));
        const lo = Math.min(peer, uid),
          hi = Math.max(peer, uid);
        if (action === "send") {
          await q(
            "insert into conversations values($1,$2) on conflict do nothing",
            lo,
            hi,
          );
          await q(
            "insert into messages(lo,hi,sender,body) values($1,$2,$3,$4)",
            lo,
            hi,
            uid,
            str(b.body, 4000),
          );
        }
        if (!guest)
          await q(
            "update messages set seen=true where lo=$1 and hi=$2 and sender=$3 and not seen",
            lo,
            hi,
            peer,
          );
        return {
          messages: await q(
            "select id,sender,body,created,seen from messages where lo=$1 and hi=$2 order by id",
            lo,
            hi,
          ),
        };
      }
      if (action === "read") {
        const p = await one(
          "select audience from posts p where " + visible + " and id=$6",
          ...args,
          b.id,
        );
        allow(p);
        await q(
          "insert into receipts(uid,post_id,done) values($1,$2,$3) on conflict(uid,post_id) do update set done=coalesce($4,receipts.done)",
          uid,
          b.id,
          b.done === true,
          b.done ?? null,
        );
        return {};
      }
      if (["post", "withdraw"].includes(action)) {
        allow(!student);
        const old = b.id
          ? await one(
              "select * from posts where id=$1 and not withdrawn for update",
              b.id,
            )
          : null;
        if (b.id) {
          allow(old && (admin || old.author === uid));
          if (old.audience === "homework")
            allow(teacher && (await assigned(old.section_id, old.subject_id)));
        }
        if (action === "withdraw") {
          allow(old);
          await q("update posts set withdrawn=true where id=$1", b.id);
          await audit(b.id);
          return {};
        }
        const hw = b.audience === "homework";
        allow(
          !old ||
            old.audience === b.audience ||
            (admin && old.audience !== "homework" && !hw),
        );
        allow(
          hw
            ? teacher &&
                b.subject_id &&
                (await assigned(b.section_id, b.subject_id))
            : b.audience === "all" || (admin && b.audience === "teachers"),
        );
        const values = [
          b.audience,
          str(b.title),
          str(b.body, 10000),
          hw ? b.section_id : null,
          hw ? b.subject_id : null,
          hw ? date(b.due) : null,
        ];
        const post = old
          ? await one(
              "update posts set audience=$1,title=$2,body=$3,section_id=$4,subject_id=$5,due=$6 where id=$7 returning id",
              ...values,
              b.id,
            )
          : await one(
              "insert into posts(audience,title,body,section_id,subject_id,due,author) values($1,$2,$3,$4,$5,$6,$7) returning id",
              ...values,
              uid,
            );
        if (old) {
          await q(
            "delete from receipts where post_id=$1 and not done",
            post.id,
          );
          if (b.replace) await q("delete from files where post_id=$1", post.id);
        }
        await attach(post.id, null);
        check(
          (await q("select id from files where post_id=$1", post.id)).length <=
            3,
          "file",
        );
        await audit(post.id);
        return post;
      }
      if (action === "history") {
        allow(admin || teacher);
        const from = date(b.from),
          to = date(b.to);
        check(
          from <= to && Date.parse(to) - Date.parse(from) <= 366 * 86400000,
          "range",
        );
        return {
          records: await q(
            `select h.*,a.name,a.school_id,e.name as editor_name from attendance h join accounts a on a.id=h.student_id join accounts e on e.id=h.editor where day between $1 and $2 and ($3::int is null or h.section_id=$3) and ($4::int is null or student_id=$4) and ($5::text is null or status=$5) and ($6 or exists(select from assignments x where x.teacher_id=$7 and x.section_id=h.section_id)) order by day desc,a.name`,
            from,
            to,
            b.section_id,
            b.student_id,
            b.status,
            admin,
            uid,
          ),
        };
      }
      if (["attendance", "grade"].includes(action)) {
        const g = action === "grade",
          s = b.section_id,
          t = b.student_id,
          day = date(b.day);
        allow(
          (admin && !g) ||
            (teacher &&
              (!g || b.subject_id) &&
              (await assigned(s, g ? b.subject_id : null))),
        );
        const person = await one(
          "select id from accounts where id=$1 and role='student' and active and section_id=$2 for share",
          t,
          s,
        );
        if (g) {
          allow(
            person &&
              (await one(
                "select from terms join sections using(year_id) where terms.id=$1 and sections.id=$2",
                b.term_id,
                s,
              )),
          );
          const vals = [
            str(b.name),
            b.score,
            b.maximum,
            day,
            str(b.feedback || "-", 1000) === "-" ? null : b.feedback,
            uid,
            t,
            s,
            b.subject_id,
            b.term_id,
          ];
          check(
            typeof b.score === "number" &&
              typeof b.maximum === "number" &&
              b.score >= 0 &&
              b.score <= b.maximum &&
              b.maximum > 0,
            "score",
          );
          const old = b.id
            ? await one("select * from grades where id=$1 for update", b.id)
            : null;
          if (b.id)
            allow(
              old &&
                old.section_id === s &&
                old.student_id === t &&
                old.subject_id === b.subject_id,
            );
          const result = old
            ? await one(
                "update grades set name=$1,score=$2,maximum=$3,day=$4,feedback=$5,editor=$6,changed=now(),term_id=$7 where id=$8 returning *",
                ...vals.slice(0, 6),
                b.term_id,
                b.id,
              )
            : await one(
                "insert into grades(name,score,maximum,day,feedback,editor,student_id,section_id,subject_id,term_id) values($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) returning *",
                ...vals,
              );
          await audit(result.id, {
            previousEditor: old?.editor,
            day: result.day,
          });
          return {};
        }
        const old = await one(
          "select * from attendance where student_id=$1 and day=$2 for update",
          t,
          day,
        );
        allow(old ? old.section_id === s && (admin || person) : person);
        const result = old
          ? await one(
              "update attendance set status=$1,editor=$2,changed=now() where student_id=$3 and day=$4 returning *",
              b.status,
              uid,
              t,
              day,
            )
          : await one(
              "insert into attendance values($1,$2,$3,$4,$5,now()) returning *",
              t,
              day,
              s,
              b.status,
              uid,
            );
        await audit(t, { old, result });
        return {};
      }
      allow(admin);
      if (action === "catalog" || action === "remove") {
        const k = b.kind;
        if (k === "calendar") {
          if (action === "remove")
            await q("delete from calendar where day=$1", date(b.day));
          else
            await q(
              "insert into calendar values($1,$2,$3) on conflict(day) do update set name=$3,school=$2",
              date(b.day),
              b.school,
              str(b.name),
            );
        } else {
          check(typeof k === "string" && Object.hasOwn(catalogs, k));
          const cols = [...catalogs[k]];
          if (action === "remove")
            await q("delete from " + k + " where id=$1", b.id);
          else {
            if (k === "assignments")
              allow(
                await one(
                  "select from accounts where id=$1 and role='teacher' and not deleted",
                  b.teacher_id,
                ),
              );
            else {
              str(b.name);
              cols.push("name");
            }
            const vals = cols.map((c) => b[c]);
            if (b.id) {
              if (k === "sections" || k === "terms")
                check(
                  await one(
                    "select from " +
                      k +
                      " where id=$1 and year_id=$2" +
                      (k === "sections" ? " and class_id=$3" : ""),
                    b.id,
                    b.year_id,
                    ...(k === "sections" ? [b.class_id] : []),
                  ),
                );
              check(
                await one(
                  "update " +
                    k +
                    " set " +
                    cols.map((c, i) => c + "=$" + (i + 1)).join(",") +
                    " where id=$" +
                    (cols.length + 1) +
                    " returning id",
                  ...vals,
                  b.id,
                ),
              );
            } else
              b.id = (
                await one(
                  "insert into " +
                    k +
                    "(" +
                    cols.join(",") +
                    ") values(" +
                    cols.map((_, i) => "$" + (i + 1)).join(",") +
                    ") returning id",
                  ...vals,
                )
              ).id;
          }
        }
        await audit(k + ":" + (b.day || b.id));
        return { id: b.id };
      }
      if (action === "account" && !b.id) {
        const c = await issue(b.code);
        const u = await one(
          "insert into accounts(name,school_id,role,section_id,lookup,hash) values($1,$2,$3,$4,$5,$6) returning id",
          str(b.name),
          str(b.school_id),
          b.role,
          b.role === "student" ? b.section_id : null,
          c.lookup,
          c.hash,
        );
        await audit(u.id);
        return { ...u, code: c.code };
      }
      if (
        [
          "account",
          "disable",
          "activate",
          "reset",
          "reissue",
          "delete",
        ].includes(action)
      ) {
        const a = await one(
          "select id,role,active from accounts where id=$1 and not deleted for update",
          b.id,
        );
        allow(a);
        if (
          a.active &&
          a.role === "admin" &&
          (["disable", "delete"].includes(action) ||
            (action === "account" && b.role !== "admin"))
        )
          check(
            await one(
              "select from accounts where active and role='admin' and id<>$1",
              a.id,
            ),
            "last",
          );
        let result = {};
        if (action === "account") {
          await q(
            "update accounts set name=$1,school_id=$2,role=$3,section_id=$4 where id=$5",
            str(b.name),
            str(b.school_id),
            b.role,
            b.role === "student" ? b.section_id : null,
            a.id,
          );
          if (b.role !== "teacher")
            await q("delete from assignments where teacher_id=$1", a.id);
        } else if (action === "reissue") {
          const c = await issue(b.code);
          await q(
            "update accounts set lookup=$1,hash=$2 where id=$3",
            c.lookup,
            c.hash,
            a.id,
          );
          result.code = c.code;
        } else if (action === "delete") {
          check(b.confirm === true);
          await q(
            "update accounts set deleted=true,active=false,lookup=null,hash=null,prefs='{}' where id=$1",
            a.id,
          );
          await q("delete from assignments where teacher_id=$1", a.id);
        } else if (action !== "reset")
          await q(
            "update accounts set active=$1 where id=$2",
            action === "activate",
            a.id,
          );
        if (action === "delete" || (action === "account" && a.role !== b.role))
          await q("delete from second_factors where uid=$1", a.id);
        if (["delete", "reset", "reissue"].includes(action))
          await q("delete from devices where uid=$1", a.id);
        else if (action !== "activate")
          await q("delete from sessions where uid=$1", a.id);
        await audit(a.id);
        return result;
      }
      if (action === "monthly") {
        return {
          rows: await q(
            "select * from lessons where schedule_id=$1 order by day,slot",
            b.id,
          ),
          files: await q(
            "select id,name from files where schedule_id=$1",
            b.id,
          ),
        };
      }
      if (["preview", "publish"].includes(action)) {
        const s = b.section_id,
          month = date(b.month + "-01");
        check(
          await one(
            "select from sections where id=$1 and year_id=$2 and class_id=$3",
            s,
            b.year_id,
            b.class_id,
          ),
        );
        const result = timetable(
          b.csv,
          b.month,
          await q("select * from subjects"),
          await q(
            "select school_id,subject_id,teacher_id from accounts join assignments on teacher_id=accounts.id where active and assignments.section_id=$1",
            s,
          ),
        );
        if (action === "preview") return result;
        check(!result.errors.length, "csv");
        const sched = await one(
          "insert into schedules(section_id,month) values($1,$2) on conflict(section_id,month) do update set month=$2 returning id",
          s,
          month,
        );
        await q("delete from lessons where schedule_id=$1", sched.id);
        for (const row of result.rows)
          await q(
            "insert into lessons values($1,$2,$3,$4,$5,$6,$7)",
            sched.id,
            ...Object.values(row),
          );
        if (b.replace)
          await q("delete from files where schedule_id=$1", sched.id);
        await attach(null, sched.id);
        check(
          (await q("select id from files where schedule_id=$1", sched.id))
            .length <= 3,
          "file",
        );
        await audit(sched.id);
        return sched;
      }
      check(false);
    }
    const result = await run();
    await q("commit");
    if (
      [
        "mfaEnable",
        "mfaDisable",
        "reissue",
        "reset",
        "delete",
        "disable",
      ].includes(action)
    )
      event(action);
    res.json(result);
  } catch (e) {
    await q("rollback");
    throw e;
  } finally {
    db.release();
  }
});
app.use((e, req, res, next) => {
  const key =
    e.key ||
    { 23505: "duplicate", 23503: "linked", 23514: "invalid", 23502: "invalid" }[
      e.code
    ] ||
    (e.status === 413
      ? "file"
      : e.status === 400 || e.code?.startsWith("22")
        ? "invalid"
        : "server");
  if (
    [
      "server",
      "credentials",
      "otpInvalid",
      "limit",
      "quota",
      "forbidden",
    ].includes(key)
  )
    event(key);
  if (e.status === 429)
    res.set("Retry-After", key === "limit" ? "300" : "86400");
  res.status(e.status || (key === "server" ? 500 : 400)).json({ error: key });
});
if (
  process.argv[1] &&
  import.meta.url === pathToFileURL(process.argv[1]).href
) {
  const [cmd, name, id] = process.argv.slice(2);
  if (cmd === "serve")
    timeouts(
      app.listen(
        Number(process.env.PORT || 4100),
        process.env.HOST || "127.0.0.1",
      ),
    );
  else {
    if (cmd === "migrate") await migrate();
    else if (cmd === "bootstrap") {
      check(process.stdout.isTTY, "terminal");
      process.stdout.write(
        "Store privately now: " + (await bootstrap(name, id)) + "\n",
      );
    } else if (cmd === "seed") {
      check(process.env.NODE_ENV === "development");
      await pool.query(
        readFileSync(new URL("dev.sql", import.meta.url), "utf8"),
      );
    } else throw Error("Expected migrate, bootstrap, seed or serve");
    await pool.end();
  }
}
