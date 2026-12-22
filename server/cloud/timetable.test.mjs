import { test } from "node:test";
import assert from "node:assert/strict";
import { DatabaseSync } from "node:sqlite";
import { createHash } from "node:crypto";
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
