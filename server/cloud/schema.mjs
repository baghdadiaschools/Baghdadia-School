// Immutable v1 SQLite migration, including the isolated read-only sample school.
export const ddl = `create table years(id integer primary key autoincrement,name text unique not null) strict;
create table classes(id integer primary key autoincrement,name text unique not null) strict;
create table subjects(id integer primary key autoincrement,name text unique not null) strict;
create table sections(id integer primary key autoincrement,name text not null, class_id integer not null references classes(id),year_id integer not null references years(id), unique(class_id,year_id,name)) strict;
create table terms(id integer primary key autoincrement,name text not null,year_id integer not null references years(id),unique(name,year_id)) strict;
create table calendar(day text primary key,school integer not null,name text not null) strict;
create table accounts(id integer primary key autoincrement,name text not null,school_id text unique not null,role text not null check(role in ('student','teacher','admin')),section_id integer references sections(id),active integer not null default true,deleted integer default false not null,lookup text unique,hash text,prefs text not null default '{}',check((role='student')=(section_id is not null))) strict;
create table devices(uid integer not null references accounts(id), proof text not null, enrolled text default (strftime('%Y-%m-%dT%H:%M:%fZ','now')), primary key(uid,proof)) strict;
create table sessions(token text primary key, uid integer not null, proof text not null, expires text default (strftime('%Y-%m-%dT%H:%M:%fZ','now','+30 days')), unique(uid,proof), foreign key(uid,proof) references devices(uid,proof) on delete cascade) strict;
create table assignments(id integer primary key autoincrement,teacher_id integer not null references accounts(id),section_id integer not null references sections(id),subject_id integer not null references subjects(id),unique(teacher_id,section_id,subject_id)) strict;
create table schedules(id integer primary key autoincrement,section_id integer not null references sections(id),month text not null,unique(section_id,month)) strict;
create table lessons(schedule_id integer references schedules(id),day text,slot integer check(slot between 1 and 7),subject_id integer not null references subjects(id), teacher_id integer references accounts(id), start_time text,end_time text,primary key(schedule_id,day,slot)) strict;
create table posts(id integer primary key autoincrement,author integer not null references accounts(id),audience text not null check(audience in ('teachers','all','homework')),section_id integer references sections(id),subject_id integer references subjects(id),title text not null,body text not null,due text,created text default (strftime('%Y-%m-%dT%H:%M:%fZ','now')),withdrawn integer default false) strict;
create table receipts(uid integer references accounts(id),post_id integer references posts(id),done integer default false,primary key(uid,post_id)) strict;
create table files(id integer primary key autoincrement,post_id integer references posts(id),schedule_id integer references schedules(id),name text not null,data blob not null, check((post_id is null) <> (schedule_id is null))) strict;
create table grades(id integer primary key autoincrement,student_id integer not null references accounts(id),section_id integer not null references sections(id),subject_id integer not null references subjects(id),term_id integer not null references terms(id),name text not null,score real not null,maximum real not null,day text not null,feedback text,editor integer references accounts(id),changed text default (strftime('%Y-%m-%dT%H:%M:%fZ','now')),check(score>=0 and score<=maximum and maximum>0),unique(student_id,subject_id,term_id,name)) strict;
create table attendance(student_id integer references accounts(id),day text,section_id integer not null references sections(id),status text not null check(status in ('present','absent','late','excused')),editor integer references accounts(id),changed text default (strftime('%Y-%m-%dT%H:%M:%fZ','now')),primary key(student_id,day)) strict;
create table conversations(lo integer references accounts(id),hi integer references accounts(id),primary key(lo,hi),check(lo<hi)) strict;
create table messages(id integer primary key autoincrement,lo integer,hi integer, sender integer references accounts(id),body text not null,created text default (strftime('%Y-%m-%dT%H:%M:%fZ','now')),seen integer default false,foreign key(lo,hi) references conversations(lo,hi),check(sender in(lo,hi))) strict;
create index thread_idx on messages(lo,hi,id);
create table audit(id integer primary key autoincrement, actor integer references accounts(id),action text,target text,detail text,created text default (strftime('%Y-%m-%dT%H:%M:%fZ','now'))) strict;
create table attempts(key text primary key,n integer,until_at text) strict;
create table second_factors(
 uid integer primary key references accounts(id), encrypted text not null,
 pending_session text, expires text, last_step integer,
 check ((pending_session is null)=(expires is null))
) strict;
create table usage_daily(uid integer references accounts(id), day text, requests integer not null,
  upload_bytes integer not null default 0, primary key(uid,day)) strict;
create table cost_reservations(operation text primary key, uid integer not null references accounts(id),
  day text not null, cents integer not null check(cents>0)) strict;
create index cost_period on cost_reservations(day,uid);
create table budget_alerts(period text,threshold integer,created text default (strftime('%Y-%m-%dT%H:%M:%fZ','now')), primary key(period,threshold)) strict;
create index session_expiry on sessions(expires);
create index post_files on files(post_id);
create index schedule_files on files(schedule_id);
create index unread_lo on messages(lo) where not seen;
create index unread_hi on messages(hi) where not seen;
create index attempts_expiry on attempts(until_at);
`;

export const tables = [...ddl.matchAll(/create table (\w+)/g)].map((m) => m[1]);
const names = new RegExp("\\b(" + tables.join("|") + ")\\b", "g");
export const preview = (sql) =>
  sql.replace(names, "demo_$1").replace("as demo_files", "as files");

// Only the isolated sample school is moved. Look up the chart section by
// name because an existing installation may have assigned different IDs.
export function pinGuestSection(sql) {
  const dest = sql
    .exec(
      `select s.id from demo_sections s
    join demo_classes c on c.id=s.class_id join demo_years y on y.id=s.year_id
    where c.name='الرابع الإعدادي' and s.name='أجنبي' and y.name='2026–2027'`,
    )
    .toArray()[0];
  const source = sql
    .exec(
      "select section_id from demo_accounts where school_id='DEMO-01' and role='student'",
    )
    .one().section_id;
  if (!dest) {
    // The initial single-section sample precedes the chart import.
    if (sql.exec("select count(*) as n from demo_sections").one().n !== 1)
      throw Error("Missing fourth preparatory English preview");
    sql.exec("update demo_classes set name='الرابع الإعدادي' where id=1");
    sql.exec("update demo_sections set name='أجنبي' where id=1");
    return;
  }
  if (source === dest.id) return;
  for (const table of [
    "accounts",
    "assignments",
    "attendance",
    "grades",
    "posts",
  ]) {
    sql.exec(
      "update demo_" + table + " set section_id=? where section_id=?",
      dest.id,
      source,
    );
  }
}

export function initialize(sql) {
  sql.exec(
    "CREATE TABLE IF NOT EXISTS school_config(id INTEGER PRIMARY KEY CHECK(id=1),wrapped TEXT NOT NULL,guest TEXT NOT NULL,zone TEXT NOT NULL, stamp TEXT NOT NULL) STRICT",
  );
  if (
    sql.exec("SELECT name FROM sqlite_master WHERE name='accounts'").toArray()
      .length
  ) {
    pinGuestSection(sql);
    return;
  }
  sql.exec(ddl);
  sql.exec(preview(ddl).replaceAll("create index ", "create index demo_"));
  sql.exec(`create table slots(n integer primary key);
 insert into slots values (1),(2),(3),(4),(5),(6),(7);
 create table guest_sessions(token text primary key,proof text not null,created text default(strftime('%Y-%m-%dT%H:%M:%fZ','now')), expires text default(strftime('%Y-%m-%dT%H:%M:%fZ','now','+1 hour')), prefs text not null default '{}') strict;
 create index guest_expiry on guest_sessions(expires);`);
  sql.exec(
    preview(`insert into years(name) values ('2026–2027');
insert into classes(name) values ('السادس');
insert into sections(name,year_id,class_id) values ('أ',1,1);
insert into terms(name,year_id) values ('الفصل الأول',1);
insert into subjects(name) values ('الرياضيات'),('العربية'),('العلوم'),('English'),('التاريخ'),('الفنون'),('الرياضة');
insert into accounts(name,school_id,role,section_id) values
  ('عمر كريم','DEMO-01','student',1),('ليلى عدنان','DEMO-02','teacher',null),('إدارة المدرسة','DEMO-03','admin',null);
insert into assignments(teacher_id,section_id,subject_id) values (2,1,1),(2,1,3);
insert into conversations values (1,2);
insert into messages(lo,hi,sender,body) values
  (1,2,2,'تذكّر إحضار دفتر العلوم غداً.'),(1,2,1,'شكراً أستاذة ليلى، سأحضره.');
insert into posts(author,audience,title,body,section_id,subject_id,due) values
  (3,'all','معرض العلوم','نستقبل أفكار مشاريعكم في مكتبة المدرسة.',null,null,null),
  (3,'teachers','اجتماع المدرسين','يرجى إحضار خطط الدروس إلى الاجتماع.',null,null,null),
  (2,'homework','مقارنة الكسور','حلّ التمارين من الأول إلى السادس.',1,1,'2000-01-02');
insert into grades(student_id,section_id,subject_id,term_id,name,score,maximum,day,editor)
  values (1,1,1,1,'اختبار الكسور',18,20,'2000-01-01',2);
insert into attendance values (1,'2000-01-01',1,'present',2,CURRENT_TIMESTAMP);
insert into schedules(section_id,month) values (1,'2000-01-01');
insert into lessons(schedule_id,day,slot,subject_id,teacher_id,start_time,end_time)
 select 1,'2000-01-02',n,n,case when n in (1,3) then 2 end,printf('%02d:%02d:00',8+(n-1)*50/60,(n-1)*50%60),printf('%02d:%02d:00',8+((n-1)*50+45)/60,((n-1)*50+45)%60) from slots;
insert into audit(actor,action,target) values (3,'publish','1'),(2,'grade','1'),(2,'attendance','1');`),
  );
  pinGuestSection(sql);
}
