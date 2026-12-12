-- The app's migrations create a separate copy of the school tables here.
-- Demo identities have no login codes and no references to real accounts.
create table guest_sessions (
  token text primary key,
  proof text not null,
  created timestamptz not null default now(),
  expires timestamptz not null default now()+interval '1 hour',
  prefs jsonb not null default '{}'
);
create index guest_expiry on guest_sessions(expires);
insert into years(name) values ('2026–2027');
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
  (2,'homework','مقارنة الكسور','حلّ التمارين من الأول إلى السادس.',1,1,current_date+1);
insert into grades(student_id,section_id,subject_id,term_id,name,score,maximum,day,editor)
  values (1,1,1,1,'اختبار الكسور',18,20,current_date,2);
insert into attendance values (1,current_date,1,'present',2,now());
insert into schedules(section_id,month) values (1,date_trunc('month',current_date+1)::date);
insert into lessons(schedule_id,day,slot,subject_id,teacher_id,start_time,end_time)
  select 1,current_date+1,i,i,case when i in (1,3) then 2 end,
    time '08:00'+(i-1)*interval '50 minutes',time '08:45'+(i-1)*interval '50 minutes'
  from generate_series(1,7) i;
insert into audit(actor,action,target) values (3,'publish','1'),(2,'grade','1'),(2,'attendance','1');
