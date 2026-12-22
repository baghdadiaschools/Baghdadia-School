import { test } from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { createHash, createHmac, randomBytes } from "node:crypto";
import { schoolClock } from "./storage.mjs";
import { serve } from "./logic.mjs";
import { initialize } from "./schema.mjs";
import { chart, subjects, start, end, installChart } from "./timetable.mjs";

function school() {
  const db = new DatabaseSync(":memory:");
  const sql = {
    exec(text, ...params) {
      if (text.includes(";")) return db.exec(text);
      const rows = db.prepare(text).all(...params);
      return { toArray: () => rows, one: () => rows[0] };
    },
  };
  initialize(sql);
  return { db, sql };
}

test("Baghdad noon and midnight, full week, year change and last day for all 12 student schedules", (t) => {
  const zone = "Asia/Baghdad";
  const midnight = Date.parse("2026-12-22T21:00:00Z");
  const noon = Date.parse("2026-12-23T09:00:00Z");
  assert.deepEqual(schoolClock(zone, midnight - 1), {
    today: "2026-12-22",
    tomorrow: "2026-12-23",
    scheduleDate: "2026-12-23",
    rolloverMs: 1,
  });
  assert.deepEqual(schoolClock(zone, midnight), {
    today: "2026-12-23",
    tomorrow: "2026-12-24",
    scheduleDate: "2026-12-23",
    rolloverMs: 43200000,
  });
  assert.deepEqual(schoolClock(zone, noon - 1), {
    today: "2026-12-23",
    tomorrow: "2026-12-24",
    scheduleDate: "2026-12-23",
    rolloverMs: 1,
  });
  assert.deepEqual(schoolClock(zone, noon), {
    today: "2026-12-23",
    tomorrow: "2026-12-24",
    scheduleDate: "2026-12-24",
    rolloverMs: 43200000,
  });
  t.mock.timers.enable({ apis: ["Date"], now: midnight - 1 });
  const { db, sql } = school();
  t.after(() => db.close());
  installChart(sql);
  const pepper = randomBytes(32).toString("hex");
  const hash = (value) =>
    createHmac("sha256", pepper).update(value).digest("hex");
  const config = { zone, pepper, dailyLimit: 1000 };
  const students = chart.map(([grade, track, ...week]) => {
    const sec = db
      .prepare(
        "select s.id from sections s join classes c on s.class_id=c.id where c.name=? and s.name=?",
      )
      .get(grade, track).id;
    db.prepare(
      "insert into accounts(id,name,school_id,role,section_id) values(?,?,?,'student',?)",
    ).run(sec, grade, String(sec), sec);
    const device = randomBytes(32).toString("hex");
    const token = randomBytes(32).toString("hex");
    const proof = hash("device" + device);
    db.prepare("insert into devices(uid,proof) values(?,?)").run(sec, proof);
    db.prepare("insert into sessions(token,uid,proof) values(?,?,?)").run(
      hash("session" + token),
      sec,
      proof,
    );
    const headers = new Headers({ "X-Device": device, Authorization: token });
    return {
      week,
      read: (action) => serve(sql, config, headers, {}, action, "test"),
    };
  });
  for (const [at, expected] of [
    [midnight - 1, "2026-12-23"],
    [midnight, "2026-12-23"],
    [noon - 1, "2026-12-23"],
    [noon, "2026-12-24"],
    [noon + 86400000, "2026-12-25"],
    [noon + 2 * 86400000, "2026-12-26"],
    [noon + 3 * 86400000, "2026-12-27"],
    [noon + 4 * 86400000, "2026-12-28"],
    [noon + 5 * 86400000, "2026-12-29"],
    [Date.parse("2026-12-31T09:00Z"), "2027-01-01"],
    [Date.parse("2027-01-02T09:00Z"), "2027-01-03"],
    [Date.parse("2027-06-29T09:00Z"), "2027-06-30"],
    [Date.parse("2027-06-30T09:00Z"), "2027-07-01"],
  ]) {
    t.mock.timers.setTime(at);
    for (const { week, read } of students) {
      const state = read("state");
      const pulse = read("pulse");
      const day = new Date(expected).getUTCDay();
      assert.equal(state.scheduleDate, expected);
      assert.equal(pulse.scheduleDate, expected);
      assert.equal(pulse.scheduleVersion, state.scheduleVersion);
      assert.equal(state.calendar.school, day < 5);
      assert.deepEqual(
        state.lessons.map((l) => l.subject),
        expected > end
          ? []
          : [...(week[day] ?? "-------")].map((k) => subjects[k] ?? null),
      );
    }
  }
});

test("all dates, period numbers, subjects and empty periods from the school chart", () => {
  const { db, sql } = school();
  installChart(sql);
  installChart(sql, true);
  assert.equal(chart.length, 12);
  assert.equal(
    chart
      .map((r) => r.slice(2).join(""))
      .join("")
      .replaceAll("-", "").length,
    413,
  );
  const expected = [];
  for (const [grade, track, ...week] of chart) {
    for (let t = Date.parse(start); t <= Date.parse(end); t += 86400000) {
      const d = new Date(t);
      const row = week[d.getUTCDay()] ?? "-------";
      [...row].forEach((key, index) => {
        if (key !== "-")
          expected.push(
            [
              grade,
              track,
              d.toISOString().slice(0, 10),
              index + 1,
              subjects[key],
            ].join("|"),
          );
      });
    }
  }
  expected.sort();
  for (const p of ["", "demo_"]) {
    const count = db.prepare("select count(*) n from " + p + "schedules").get();
    assert.equal(count.n, 108);
    const actual = db
      .prepare(
        `
      select c.name||'|'||x.name||'|'||l.day||'|'||l.slot||'|'||b.name as line
      from ${p}lessons l join ${p}schedules s on s.id=l.schedule_id
      join ${p}sections x on x.id=s.section_id join ${p}classes c on c.id=x.class_id
      join ${p}subjects b on b.id=l.subject_id
      where l.teacher_id is null and l.start_time is null and l.end_time is null
        and s.month=date(l.day,'start of month') order by line
    `,
      )
      .all()
      .map((r) => r.line);
    assert.deepEqual(actual, expected);
  }
  assert.equal(db.prepare("pragma foreign_key_check").all().length, 0);
  console.log(
    expected.length,
    "lessons",
    createHash("sha256").update(expected.join("\n")).digest("hex"),
  );
  db.close();
});

test("upgrade the legacy sixth-grade guest without moving real pupils or schedules", (t) => {
  const { db, sql } = school();
  t.after(() => db.close());
  installChart(sql);
  // Simulate the previously deployed preview with section 1 in sixth Arabic.
  db.exec(`update demo_classes set name='السادس الإعدادي' where id=1;
    update demo_sections set name='عربي' where id=1;
    insert into accounts(name,school_id,role,section_id) values('Test','001','student',1);`);
  installChart(sql, true);
  const target = db
    .prepare(
      `select s.id from demo_sections s join demo_classes c on c.id=s.class_id
    where c.name='الرابع الإعدادي' and s.name='أجنبي'`,
    )
    .get().id;
  assert.notEqual(target, 1);
  initialize(sql);
  initialize(sql);
  for (const table of [
    "accounts",
    "assignments",
    "attendance",
    "grades",
    "posts",
  ]) {
    const ids = db
      .prepare(
        "select distinct section_id from demo_" +
          table +
          " where section_id is not null",
      )
      .all();
    assert.deepEqual(
      ids.map((r) => r.section_id),
      [target],
    );
  }
  assert.equal(
    db.prepare("select section_id from accounts where school_id='001'").get()
      .section_id,
    1,
  );
  assert.equal(db.prepare("select count(*) n from schedules").get().n, 108);
  assert.equal(
    db
      .prepare("select count(*) n from demo_schedules where section_id=?")
      .get(target).n,
    9,
  );
  assert.equal(db.prepare("pragma foreign_key_check").all().length, 0);
});

test("existing months, later corrections and calendar overrides survive publication and replay", () => {
  const { db, sql } = school();
  db.exec(`insert into years(name) values ('2026–2027');
    insert into classes(name) values ('الأول المتوسط');
    insert into sections(name,class_id,year_id) values ('عربي (أ)',1,1);
    insert into schedules(section_id,month) values (1,'2026-10-01');
    insert into calendar values ('2026-12-23',0,'عطلة');`);
  installChart(sql);
  assert.equal(
    db.prepare("select count(*) n from lessons where schedule_id=1").get().n,
    0,
  );
  db.exec("delete from lessons where day='2026-11-01' and slot=1");
  installChart(sql);
  assert.equal(
    db
      .prepare(
        "select count(*) n from lessons where day='2026-11-01' and slot=1",
      )
      .get().n,
    0,
  );
  assert.equal(
    db.prepare("select school from calendar where day='2026-12-23'").get()
      .school,
    0,
  );
  db.close();
});
