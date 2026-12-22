import { preview } from "./schema.mjs";

// School chart, effective Sunday 4 October 2026. The chart specifies no
// closing date. Limit this publication to the end of June, not next year.
export const year = "2026–2027";
export const start = "2026-10-04";
export const end = "2027-06-30";
export const subjects = {
  I: "إسلامية",
  M: "رياضيات",
  S: "اجتماعيات",
  A: "عربي",
  B: "أحياء",
  P: "فيزياء",
  C: "حاسوب",
  E: "إنكليزي",
  F: "فرنسي",
  K: "كيمياء",
  R: "رياضة",
  T: "فنية",
  H: "أخلاقية",
  U: "موسيقى",
  G: "إرشاد",
  J: "جرائم البعث",
};

// Grade, track/section, then Sunday through Thursday in period order.
// A dash keeps the period empty without shifting any other lessons.
export const chart = [
  [
    "الأول المتوسط",
    "عربي (أ)",
    "IMSABPC",
    "FAMEMSK",
    "EABSPRC",
    "KMEEASI",
    "AUREMHT",
  ],
  [
    "الأول المتوسط",
    "عربي (ب)",
    "SMACPRB",
    "PKMEMCA",
    "EBSKART",
    "SMEEHIA",
    "SAFEMIH",
  ],
  [
    "الثاني المتوسط",
    "عربي",
    "PIMBACS",
    "MFAKEEH",
    "BRPAECS",
    "MTKAIES",
    "MASUFME",
  ],
  [
    "الثالث المتوسط",
    "عربي",
    "BAIPMSK",
    "EMSARKT",
    "PKAEBSA",
    "EEAMMTK",
    "EMIBSAU",
  ],
  [
    "الأول المتوسط",
    "أجنبي (أ)",
    "FMCKSPI",
    "MSTEAFP",
    "FAKMESI",
    "MAEBPSE",
    "MHAAERB",
  ],
  [
    "الأول المتوسط",
    "أجنبي (ب)",
    "AASEPMK",
    "MPESATC",
    "AHISMEK",
    "FFPEBMS",
    "IFBEAMR",
  ],
  [
    "الثاني المتوسط",
    "أجنبي",
    "EFKAMIS",
    "PMFAERS",
    "MFEKAIS",
    "SMBPAEC",
    "BEMFTAP",
  ],
  [
    "الثالث المتوسط",
    "أجنبي",
    "MAFSIKP",
    "ETMASPR",
    "SMAEKBA",
    "EEAMSBP",
    "EKFMBAI",
  ],
  [
    "الرابع الإعدادي",
    "عربي",
    "MPEIABG",
    "JEKMCAK",
    "AIPETBR",
    "ECMATMK",
    "EBUMAPR",
  ],
  [
    "الرابع الإعدادي",
    "أجنبي",
    "BKMIAET",
    "JCBMPAE",
    "AIMRPBE",
    "REMATCK",
    "FFEPAKU",
  ],
  [
    "الخامس الإعدادي",
    "عربي",
    "PPKRBA-",
    "MMPTBEM",
    "IKCRBA-",
    "MMEACK-",
    "EETAIU-",
  ],
  [
    "السادس الإعدادي",
    "عربي",
    "KKBBPEE",
    "PPAAMME",
    "AABBI--",
    "EEMKKMM",
    "AAEIPP-",
  ],
];

// Run inside the school's transactionSync. Only add previously unpublished
// months. A completed migration never recreates intentionally removed data.
export function installChart(sql, demo = false) {
  const run = (stmt, ...args) => sql.exec(demo ? preview(stmt) : stmt, ...args);
  const tag = "weekly-chart-" + start;
  if (
    run(
      "select 1 from audit where action='timetable_import' and target=?",
      tag,
    ).toArray().length
  )
    return;
  if (demo) {
    // Replace only the synthetic preview, retaining its account/assignment IDs.
    run(
      "delete from lessons where schedule_id=1 and exists (select 1 from schedules where id=1 and section_id=1)",
    );
    run("delete from schedules where id=1 and section_id=1");
    run("update classes set name=? where id=1", chart.at(-1)[0]);
    run("update sections set name=? where id=1", chart.at(-1)[1]);
    for (const [id, key] of [
      [1, "M"],
      [2, "A"],
      [4, "E"],
      [6, "T"],
      [7, "R"],
    ])
      run("update subjects set name=? where id=?", subjects[key], id);
  }
  const lookup = (table, name) => {
    run(
      "insert into " + table + "(name) values (?) on conflict(name) do nothing",
      name,
    );
    return run("select id from " + table + " where name=?", name).one().id;
  };
  const y = lookup("years", year);
  const ids = Object.fromEntries(
    Object.entries(subjects).map(([key, name]) => [
      key,
      lookup("subjects", name),
    ]),
  );
  let published = 0;
  for (const [grade, section, ...week] of chart) {
    const c = lookup("classes", grade);
    run(
      "insert into sections(class_id,year_id,name) values(?,?,?) on conflict do nothing",
      c,
      y,
      section,
    );
    const id = run(
      "select id from sections where class_id=? and year_id=? and name=?",
      c,
      y,
      section,
    ).one().id;
    const months = run(
      `with recursive dates(m) as (
        select date(?,'start of month') union all
        select date(m,'+1 month') from dates where m < date(?,'start of month')
      ) insert or ignore into schedules(section_id,month) select ?,m from dates returning id`,
      start,
      end,
      id,
    ).toArray();
    if (!months.length) continue;
    published += months.length;
    const periods = [];
    const values = [];
    if (week.length !== 5) throw Error("Invalid week");
    week.forEach((row, day) => {
      if (row.length !== 7) throw Error("Invalid day");
      [...row].forEach((key, slot) => {
        if (key === "-") return;
        if (!ids[key]) throw Error("Unknown subject");
        periods.push(`(${day},${slot + 1},?)`);
        values.push(ids[key]);
      });
    });
    run(
      `with recursive dates(d) as (
        select ? union all select date(d,'+1 day') from dates where d < ?
      ), periods(weekday,slot,subject) as (values ${periods.join(",")})
      insert into lessons(schedule_id,day,slot,subject_id)
      select s.id,d,p.slot,p.subject from dates
      join periods p on p.weekday=cast(strftime('%w',d) as integer)
      join schedules s on s.month=date(d,'start of month')
      where s.id in (${months.map(() => "?").join(",")})`,
      start,
      end,
      ...values,
      ...months.map((m) => m.id),
    );
  }
  run(
    "insert into audit(action,target,detail) values('timetable_import',?,?)",
    tag,
    JSON.stringify({ start, end, published }),
  );
}
