import { parse } from "csv-parse/sync";
import {
  createHmac,
  randomBytes,
  scryptSync,
  timingSafeEqual,
} from "node:crypto";
import { enroll, verifyFactor } from "./factor.mjs";
import { preview } from "./schema.mjs";
import { start as chartStart } from "./timetable.mjs";
import { query, throttle, localDay, schoolClock } from "./storage.mjs";
const random = () => randomBytes(32).toString("hex");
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

function hash(code, salt = random()) {
  return (
    salt +
    ":" +
    scryptSync(code, salt, 64, {
      N: 32768,
      r: 8,
      p: 3,
      maxmem: 67108864,
    }).toString("hex")
  );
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

export function serve(sql, config, req, b, action, ip) {
  const { pepper, guest: guestVerifier, zone } = config;
  const guestEnabled = /^[a-f0-9]{64}:[a-f0-9]{128}$/.test(guestVerifier);
  const digest = (x) => createHmac("sha256", pepper).update(x).digest("hex");
  const device = req.get("X-Device") || "",
    token = digest("session" + (req.get("Authorization") || ""));
  let sample = false;
  const q = (sqlText, ...args) =>
    query(sql, sample ? preview(sqlText) : sqlText, ...args);
  const one = (...args) => q(...args)[0];
  const { dailyLimit, uploadLimit } = config;
  check(typeof b === "object" && b && !Array.isArray(b));
  check(/^[a-f0-9]{64}$/.test(device), "session", 401);
  const proof = digest("device" + device);
  function issue(custom) {
    const code = custom || randomBytes(15).toString("base64url");
    if (custom)
      check(
        typeof custom === "string" &&
          /^(?=.*[A-Za-z])(?=.*\d)[A-Za-z0-9_-]{16,64}$/.test(custom),
        "weak",
      );
    return { code, lookup: digest("code" + code), hash: hash(code) };
  }
  if (action === "login") {
    const code = str(b.code, 100);
    const u = one(
      "select id,role,hash from accounts where lookup=$1 and active and not deleted",
      digest("code" + code),
    );
    const verifier = u?.hash ?? (guestEnabled ? guestVerifier : null);
    const actual = hash(code, verifier?.split(":")[0]);
    check(
      verifier && timingSafeEqual(Buffer.from(actual), Buffer.from(verifier)),
      "credentials",
      401,
    );
    if (u?.role === "admin") {
      const factor = one(
        "select * from second_factors where uid=$1 and pending_session is null",
        u.id,
      );
      if (factor) {
        check(b.otp, "otpRequired", 401);
        verifyFactor(q, factor, b.otp, check, pepper);
      }
    }
    q("update attempts set n=max(n-1,0) where key=$1", digest(ip));
    if (!u) {
      const session = "guest_" + random();
      sample = true;
      q(
        "delete from guest_sessions where expires<=strftime('%Y-%m-%dT%H:%M:%fZ','now')",
      );
      q(
        "insert into guest_sessions(token,proof) values($1,$2)",
        digest("session" + session),
        proof,
      );
      const today = localDay(zone);
      // Keep relative dates useful without creating real timetable entries.
      if (
        one("update attendance set day=$1 where day<>$1 returning day", today)
      ) {
        q("update grades set day=$1", today);
        q(
          "update posts set due=date($1,'+1 day') where audience='homework'",
          today,
        );
        // Only roll the original v1 preview placeholder. Published chart
        // months (including those in the preview school) have fixed dates.
        q(
          "update schedules set month=date($1,'+1 day','start of month') where id=1",
          today,
        );
        q(
          "update lessons set day=date($1,'+1 day') where schedule_id=1",
          today,
        );
      }
      return { session, guest: true };
    }
    // Retire expired or logged-out devices without affecting other logins.
    q(
      `delete from devices as d where d.uid=$1 and not exists
            (select 1 from sessions s where s.uid=d.uid and s.proof=d.proof and s.expires>strftime('%Y-%m-%dT%H:%M:%fZ','now'))`,
      u.id,
    );
    q(
      "insert into devices(uid,proof) values($1,$2) on conflict (uid,proof) do nothing",
      u.id,
      proof,
    );
    const session = random();
    q(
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

    sample = true;
    check(guestEnabled, "session", 401);
    check(["student", "teacher", "admin"].includes(view), "forbidden", 403);
    me = one(
      `select a.id,a.name,a.school_id,a.role,a.section_id,g.prefs,g.created as enrolled
             from guest_sessions g cross join accounts a
            where g.token=$1 and g.proof=$2 and g.expires>strftime('%Y-%m-%dT%H:%M:%fZ','now') and a.role=$3`,
      token,
      proof,
      view,
    );
    check(me, "session", 401);
    check(throttle("preview:" + token, 100), "limit", 429);
    if (action === "logout") {
      q("delete from guest_sessions where token=$1", token);
      return {};
    }
    check(guestReads.has(action) || action === "prefs", "guestReadOnly", 403);
  } else {
    allow(!view);
    me = one(
      `select a.id,name,school_id,role,section_id,prefs,d.enrolled
           from accounts a join devices d on d.uid=a.id
           join sessions s on s.uid=d.uid and s.proof=d.proof
          where s.token=$1 and s.proof=$2 and active and not deleted and expires>strftime('%Y-%m-%dT%H:%M:%fZ','now')`,
      token,
      proof,
    );
    check(me, "session", 401);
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
      const used = one(
        `insert into usage_daily(uid,day,requests) values($1,date('now'),1)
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
    audit(uid);
    return {
      profile: me,
      grades: q(
        "select subject_id,term_id,name,score,maximum,day,feedback from grades where student_id=$1",
        uid,
      ),
      attendance: q(
        "select day,status,section_id from attendance where student_id=$1",
        uid,
      ),
      messages: q(
        "select body,created from messages where sender=$1 order by id",
        uid,
      ),
      publications: q(
        "select title,body,created,due from posts where author=$1",
        uid,
      ),
    };
  }
  if (["mfaStart", "mfaEnable", "mfaDisable"].includes(action)) {
    allow(admin);
    check(throttle("factor:" + uid, 8), "limit", 429);
    const factor = one("select * from second_factors where uid=$1", uid);
    if (action !== "mfaEnable") {
      const { hash: stored } = one(
        "select hash from accounts where id=$1",
        uid,
      );
      check(
        timingSafeEqual(
          Buffer.from(stored),
          Buffer.from(hash(str(b.code, 100), stored.split(":")[0])),
        ),
        "credentials",
        401,
      );
    }
    if (action === "mfaStart") {
      allow(!factor || factor.pending_session);
      const { encrypted, uri } = enroll(uid, pepper);
      q(
        `insert into second_factors(uid,encrypted,pending_session,expires) values($1,$2,$3,strftime('%Y-%m-%dT%H:%M:%fZ','now','+10 minutes'))
            on conflict(uid) do update set encrypted=$2,pending_session=$3,expires=excluded.expires`,
        uid,
        encrypted,
        token,
      );
      audit(uid);
      return { uri };
    }
    if (action === "mfaEnable")
      allow(
        factor?.pending_session === token &&
          Date.parse(factor.expires) > Date.now(),
      );
    else allow(factor && factor.pending_session === null);
    verifyFactor(q, factor, b.otp, check, pepper);
    if (action === "mfaDisable")
      q("delete from second_factors where uid=$1", uid);
    q("delete from sessions where uid=$1 and token<>$2", uid, token);
    audit(uid);
    return {};
  }
  const assigned = (section, subject = null) =>
    one(
      "select 1 from assignments where teacher_id=$1 and section_id=$2 and ($3 is null or subject_id=$3)",
      uid,
      section,
      subject,
    );
  const people = () =>
    q(
      `select distinct a.id,a.name,a.role,a.section_id,${student ? "null" : "a.school_id"} as school_id from accounts a where active and not deleted and id<>$1 and (
 ($2 and a.role in ('student','teacher')) or
 ($3 and a.role='student' and exists(select 1 from assignments x where x.teacher_id=$1 and x.section_id=a.section_id)) or
 ($4 and a.role='teacher' and exists(select 1 from assignments x where x.teacher_id=a.id and x.section_id=$5)) or
 (a.role='admin' and exists(select 1 from conversations where lo=min(a.id,$1) and hi=max(a.id,$1)))) order by name`,
      uid,
      admin,
      teacher,
      student,
      sec,
    );
  const visible = `not p.withdrawn and (p.audience='all' or (p.audience='teachers' and $1) or (p.audience='homework' and ((p.section_id=$2 and $3) or (p.author=$4 and $5 and exists(select 1 from assignments x where x.teacher_id=$4 and x.section_id=p.section_id and x.subject_id=p.subject_id)))))`;
  const args = [!student, sec, student, uid, teacher];
  function attach(post, schedule) {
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
        one(
          "update usage_daily set upload_bytes=upload_bytes+$2 where uid=$1 and day=date('now') and upload_bytes+$2<=$3 returning uid",
          uid,
          data.length,
          uploadLimit,
        ),
        "quota",
        429,
      );
      q(
        "insert into files(post_id,schedule_id,name,data) values($1,$2,$3,$4)",
        post,
        schedule,
        name,
        data,
      );
    }
  }
  if (action === "logout") {
    q("delete from sessions where token=$1", token);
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
        "update guest_sessions set prefs=json_patch(prefs,$1) where token=$2 returning prefs",
        p,
        token,
      );
    return one(
      "update accounts set prefs=json_patch(prefs,$1) where id=$2 returning prefs",
      p,
      uid,
    );
  }
  // Use the same scoped view for the dashboard and its change detector.
  // Do not send another section's revision or any attachment contents.
  const schedule = (day) => {
    const calendar = one("select * from calendar where day=$1", day) || {
      school: ![5, 6].includes(new Date(day).getUTCDay()),
    };
    const sched = one(
      "select id from schedules where section_id=$1 and month=date($2,'start of month')",
      sec,
      day,
    );
    const lessons = sched
      ? q(
          `select n as slot,l.subject_id,b.name as subject,a.name as teacher,l.start_time,l.end_time
         from slots left join lessons l on l.slot=n and l.day=$1 and l.schedule_id=$2
         left join accounts a on a.id=l.teacher_id left join subjects b on b.id=l.subject_id order by n`,
          day,
          sched.id,
        )
      : [];
    const references = sched
      ? q(
          "select id,name from files where schedule_id=$1 order by id",
          sched.id,
        )
      : [];
    return {
      calendar,
      lessons,
      references,
      scheduleVersion: digest(
        JSON.stringify([day, sec, calendar, lessons, references]),
      ),
    };
  };
  const counts = () =>
    q(
      "select sender,count(*) as n,max(id) as latest from messages where (lo=$1 or hi=$1) and sender<>$1 and not seen group by sender",
      uid,
    );
  if (action === "pulse") {
    const dates = schoolClock(zone);
    return {
      counts: counts(),
      ...dates,
      ...(student && !guest
        ? { scheduleVersion: schedule(dates.tomorrow).scheduleVersion }
        : {}),
      latest: one("select max(id) as id from posts p where " + visible, ...args)
        .id,
    };
  }
  if (action === "state") {
    const state = {
      me,
      ...schoolClock(zone),
      people: people(),
      counts: counts(),
    };
    for (const key of Object.keys(catalogs))
      state[key] = q(
        "select * from " +
          key +
          (key === "assignments" && !admin ? " where teacher_id=$1" : "") +
          " order by id",
        ...(key === "assignments" && !admin ? [uid] : []),
      );
    if (admin) {
      if (!guest)
        me.mfa = !!one(
          "select 1 from second_factors where uid=$1 and pending_session is null",
          uid,
        );
      // Only the active student roster contributes to today's coverage.
      state.coverage = one(
        `select count(h.student_id) as recorded,
                    count(*) filter (where h.student_id is null) as missing,
                    count(*) filter (where h.status='absent') as absent
               from accounts a left join attendance h on h.student_id=a.id and h.day=$1
              where a.role='student' and a.active and not a.deleted`,
        state.today,
      );
      state.activity = q(
        `select a.name, l.action, l.created from audit l
              join accounts a on a.id=l.actor
              where l.action in ('account','disable','activate','reset','reissue','delete',
                'grade','attendance','catalog','remove','post','withdraw','publish')
              order by l.id desc limit 5`,
      );
      state.accounts = q(
        `select a.id,name,role,school_id,section_id,active,count(s.token) as device_count
               from accounts a left join sessions s on s.uid=a.id and s.expires>strftime('%Y-%m-%dT%H:%M:%fZ','now')
              where not deleted group by a.id order by name`,
      );
      state.calendar = q("select * from calendar order by day");
      state.schedules = q("select * from schedules order by month desc");
    }
    if (student) {
      Object.assign(state, schedule(state.tomorrow));
      // The isolated preview school has a copy of the repeating chart.
      // Read one school week. No account, teacher, file or live school data
      // is needed to switch between the twelve schedules.
      if (guest) {
        const weeks = new Map();
        for (const row of q(
          `select s.section_id, cast(strftime('%w', l.day) as integer) weekday,
                  l.slot, l.subject_id
             from schedules s join lessons l on l.schedule_id=s.id
            where s.month=date($1,'start of month')
              and l.day between $1 and date($1,'+4 days')
            order by s.id,l.day,l.slot`,
          chartStart,
        )) {
          if (!weeks.has(row.section_id))
            weeks.set(row.section_id, {
              section_id: row.section_id,
              days: Array.from({ length: 5 }, () => Array(7).fill(null)),
              tomorrow: null,
            });
          weeks.get(row.section_id).days[row.weekday][row.slot - 1] =
            row.subject_id;
        }
        // Automatic mode uses the actual dated records, even when the
        // selected grade differs from the sample student's assigned grade.
        for (const row of q(
          `select s.section_id,l.slot,l.subject_id from schedules s
             left join lessons l on l.schedule_id=s.id and l.day=$1
            where s.month=date($1,'start of month')`,
          state.tomorrow,
        )) {
          const week = weeks.get(row.section_id);
          if (!week) continue;
          week.tomorrow ??= Array(7).fill(null);
          if (row.slot) week.tomorrow[row.slot - 1] = row.subject_id;
        }
        state.guestWeeks = [...weeks.values()];
      }
    }
    state.posts = q(
      `select p.*,a.name as writer,a.role as writer_role,r.uid is not null as read,r.done, coalesce((select json_group_array(json_object('id',id,'name',name)) from files where post_id=p.id),'[]') as files from posts p join accounts a on a.id=p.author left join receipts r on r.uid=$4 and r.post_id=p.id where ${visible} order by p.id desc`,
      ...args,
    );
    state.grades = student
      ? q("select * from grades where student_id=$1 order by day desc", uid)
      : teacher
        ? q(
            "select g.* from grades g join assignments x using(section_id,subject_id) join accounts a on a.id=g.student_id and a.section_id=g.section_id where x.teacher_id=$1 order by day desc",
            uid,
          )
        : [];
    return state;
  }
  if (action === "file") {
    const f = one(
      `select f.name,f.data as data from files f left join posts p on p.id=f.post_id left join schedules s on s.id=f.schedule_id where f.id=$6 and ((p.id is not null and ${visible}) or (s.id is not null and ($7 or s.section_id=$2)))`,
      ...args,
      b.id,
      admin,
    );
    allow(f);
    return { ...f, data: Buffer.from(f.data).toString("base64") };
  }
  if (["thread", "send"].includes(action)) {
    const peer = b.peer;
    allow(people().some((p) => p.id === peer));
    const lo = Math.min(peer, uid),
      hi = Math.max(peer, uid);
    if (action === "send") {
      q(
        "insert into conversations values($1,$2) on conflict do nothing",
        lo,
        hi,
      );
      q(
        "insert into messages(lo,hi,sender,body) values($1,$2,$3,$4)",
        lo,
        hi,
        uid,
        str(b.body, 4000),
      );
    }
    if (!guest)
      q(
        "update messages set seen=true where lo=$1 and hi=$2 and sender=$3 and not seen",
        lo,
        hi,
        peer,
      );
    return {
      messages: q(
        "select id,sender,body,created,seen from messages where lo=$1 and hi=$2 order by id",
        lo,
        hi,
      ),
    };
  }
  if (action === "read") {
    const p = one(
      "select audience from posts p where " + visible + " and id=$6",
      ...args,
      b.id,
    );
    allow(p);
    check(b.done == null || typeof b.done === "boolean");
    q(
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
      ? one("select * from posts where id=$1 and not withdrawn", b.id)
      : null;
    if (b.id) {
      allow(old && (admin || old.author === uid));
      if (old.audience === "homework")
        allow(teacher && assigned(old.section_id, old.subject_id));
    }
    if (action === "withdraw") {
      allow(old);
      q("update posts set withdrawn=true where id=$1", b.id);
      audit(b.id);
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
        ? teacher && b.subject_id && assigned(b.section_id, b.subject_id)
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
      ? one(
          "update posts set audience=$1,title=$2,body=$3,section_id=$4,subject_id=$5,due=$6 where id=$7 returning id",
          ...values,
          b.id,
        )
      : one(
          "insert into posts(audience,title,body,section_id,subject_id,due,author) values($1,$2,$3,$4,$5,$6,$7) returning id",
          ...values,
          uid,
        );
    if (old) {
      q("delete from receipts where post_id=$1 and not done", post.id);
      if (b.replace) q("delete from files where post_id=$1", post.id);
    }
    attach(post.id, null);
    check(
      q("select id from files where post_id=$1", post.id).length <= 3,
      "file",
    );
    audit(post.id);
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
      records: q(
        `select h.*,a.name,a.school_id,e.name as editor_name from attendance h join accounts a on a.id=h.student_id join accounts e on e.id=h.editor where day between $1 and $2 and ($3 is null or h.section_id=$3) and ($4 is null or student_id=$4) and ($5 is null or status=$5) and ($6 or exists(select 1 from assignments x where x.teacher_id=$7 and x.section_id=h.section_id)) order by day desc,a.name`,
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
          assigned(s, g ? b.subject_id : null)),
    );
    const person = one(
      "select id from accounts where id=$1 and role='student' and active and section_id=$2",
      t,
      s,
    );
    if (g) {
      allow(
        person &&
          one(
            "select 1 from terms join sections using(year_id) where terms.id=$1 and sections.id=$2",
            b.term_id,
            s,
          ),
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
      const old = b.id ? one("select * from grades where id=$1", b.id) : null;
      if (b.id)
        allow(
          old &&
            old.section_id === s &&
            old.student_id === t &&
            old.subject_id === b.subject_id,
        );
      const result = old
        ? one(
            "update grades set name=$1,score=$2,maximum=$3,day=$4,feedback=$5,editor=$6,changed=strftime('%Y-%m-%dT%H:%M:%fZ','now'),term_id=$7 where id=$8 returning *",
            ...vals.slice(0, 6),
            b.term_id,
            b.id,
          )
        : one(
            "insert into grades(name,score,maximum,day,feedback,editor,student_id,section_id,subject_id,term_id) values($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) returning *",
            ...vals,
          );
      audit(result.id, {
        previousEditor: old?.editor,
        day: result.day,
      });
      return {};
    }
    const old = one(
      "select * from attendance where student_id=$1 and day=$2",
      t,
      day,
    );
    allow(old ? old.section_id === s && (admin || person) : person);
    const result = old
      ? one(
          "update attendance set status=$1,editor=$2,changed=strftime('%Y-%m-%dT%H:%M:%fZ','now') where student_id=$3 and day=$4 returning *",
          b.status,
          uid,
          t,
          day,
        )
      : one(
          "insert into attendance values($1,$2,$3,$4,$5,strftime('%Y-%m-%dT%H:%M:%fZ','now')) returning *",
          t,
          day,
          s,
          b.status,
          uid,
        );
    audit(t, { old, result });
    return {};
  }
  allow(admin);
  if (action === "catalog" || action === "remove") {
    const k = b.kind;
    if (k === "calendar") {
      check(action === "remove" || typeof b.school === "boolean");
      if (action === "remove")
        q("delete from calendar where day=$1", date(b.day));
      else
        q(
          "insert into calendar values($1,$2,$3) on conflict(day) do update set name=$3,school=$2",
          date(b.day),
          b.school,
          str(b.name),
        );
    } else {
      check(typeof k === "string" && Object.hasOwn(catalogs, k));
      const cols = [...catalogs[k]];
      if (action === "remove") q("delete from " + k + " where id=$1", b.id);
      else {
        if (k === "assignments")
          allow(
            one(
              "select 1 from accounts where id=$1 and role='teacher' and not deleted",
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
              one(
                "select 1 from " +
                  k +
                  " where id=$1 and year_id=$2" +
                  (k === "sections" ? " and class_id=$3" : ""),
                b.id,
                b.year_id,
                ...(k === "sections" ? [b.class_id] : []),
              ),
            );
          check(
            one(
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
          b.id = one(
            "insert into " +
              k +
              "(" +
              cols.join(",") +
              ") values(" +
              cols.map((_, i) => "$" + (i + 1)).join(",") +
              ") returning id",
            ...vals,
          ).id;
      }
    }
    audit(k + ":" + (b.day || b.id));
    return { id: b.id };
  }
  if (action === "account" && !b.id) {
    const c = issue(b.code);
    const u = one(
      "insert into accounts(name,school_id,role,section_id,lookup,hash) values($1,$2,$3,$4,$5,$6) returning id",
      str(b.name),
      str(b.school_id),
      b.role,
      b.role === "student" ? b.section_id : null,
      c.lookup,
      c.hash,
    );
    audit(u.id);
    return { ...u, code: c.code };
  }
  if (
    ["account", "disable", "activate", "reset", "reissue", "delete"].includes(
      action,
    )
  ) {
    const a = one(
      "select id,role,active from accounts where id=$1 and not deleted",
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
        one(
          "select 1 from accounts where active and role='admin' and id<>$1",
          a.id,
        ),
        "last",
      );
    let result = {};
    if (action === "account") {
      q(
        "update accounts set name=$1,school_id=$2,role=$3,section_id=$4 where id=$5",
        str(b.name),
        str(b.school_id),
        b.role,
        b.role === "student" ? b.section_id : null,
        a.id,
      );
      if (b.role !== "teacher")
        q("delete from assignments where teacher_id=$1", a.id);
    } else if (action === "reissue") {
      const c = issue(b.code);
      q(
        "update accounts set lookup=$1,hash=$2 where id=$3",
        c.lookup,
        c.hash,
        a.id,
      );
      result.code = c.code;
    } else if (action === "delete") {
      check(b.confirm === true);
      q(
        "update accounts set deleted=true,active=false,lookup=null,hash=null,prefs='{}' where id=$1",
        a.id,
      );
      q("delete from assignments where teacher_id=$1", a.id);
    } else if (action !== "reset")
      q(
        "update accounts set active=$1 where id=$2",
        action === "activate",
        a.id,
      );
    if (action === "delete" || (action === "account" && a.role !== b.role))
      q("delete from second_factors where uid=$1", a.id);
    if (["delete", "reset", "reissue"].includes(action))
      q("delete from devices where uid=$1", a.id);
    else if (action !== "activate")
      q("delete from sessions where uid=$1", a.id);
    audit(a.id);
    return result;
  }
  if (action === "monthly") {
    return {
      rows: q(
        "select * from lessons where schedule_id=$1 order by day,slot",
        b.id,
      ),
      files: q("select id,name from files where schedule_id=$1", b.id),
    };
  }
  if (["preview", "publish"].includes(action)) {
    const s = b.section_id,
      month = date(b.month + "-01");
    check(
      one(
        "select 1 from sections where id=$1 and year_id=$2 and class_id=$3",
        s,
        b.year_id,
        b.class_id,
      ),
    );
    const result = timetable(
      b.csv,
      b.month,
      q("select * from subjects"),
      q(
        "select school_id,subject_id,teacher_id from accounts join assignments on teacher_id=accounts.id where active and assignments.section_id=$1",
        s,
      ),
    );
    if (action === "preview") return result;
    check(!result.errors.length, "csv");
    const sched = one(
      "insert into schedules(section_id,month) values($1,$2) on conflict(section_id,month) do update set month=$2 returning id",
      s,
      month,
    );
    q("delete from lessons where schedule_id=$1", sched.id);
    for (const row of result.rows)
      q(
        "insert into lessons values($1,$2,$3,$4,$5,$6,$7)",
        sched.id,
        ...Object.values(row),
      );
    if (b.replace) q("delete from files where schedule_id=$1", sched.id);
    attach(null, sched.id);
    check(
      q("select id from files where schedule_id=$1", sched.id).length <= 3,
      "file",
    );
    audit(sched.id);
    return sched;
  }
  check(false);
}
