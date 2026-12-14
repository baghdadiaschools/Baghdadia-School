create table second_factors(
 uid int primary key references accounts, encrypted text not null,
 pending_session text, expires timestamptz, last_step bigint,
 check ((pending_session is null)=(expires is null))
);
create table usage_daily(uid int references accounts, day date, requests int not null,
  upload_bytes bigint not null default 0, primary key(uid,day));
create table cost_reservations(operation text primary key, uid int not null references accounts,
  day date not null, cents int not null check(cents>0));
create index cost_period on cost_reservations(day,uid);
create table budget_alerts(period text,threshold int,created timestamptz default now(), primary key(period,threshold));
create index session_expiry on sessions(expires);
create index post_files on files(post_id);
create index schedule_files on files(schedule_id);
create index unread_lo on messages(lo) where not seen;
create index unread_hi on messages(hi) where not seen;
create index attempts_expiry on attempts(until_at);
create function school_uid() returns integer language sql stable as $$
 select nullif(current_setting('school.uid',true),'')::integer
$$;
create function school_role() returns text language sql stable as $$
 select current_setting('school.role',true)
$$;
alter table conversations enable row level security;
create policy participants on conversations using(school_uid() in(lo,hi));
alter table messages enable row level security;
create policy participants on messages for select using(school_uid() in(lo,hi));
create policy sender_only on messages for insert with check(sender=school_uid());
create policy recipient_only on messages for update using(school_uid() in(lo,hi) and sender<>school_uid());
alter table grades enable row level security;
create policy own_results on grades for select using(school_role()='student' and student_id=school_uid());
create policy assigned_grades on grades using(school_role()='teacher' and exists(
 select from assignments x where teacher_id=school_uid() and x.section_id=grades.section_id and x.subject_id=grades.subject_id));
alter table attendance enable row level security;
create policy own_history on attendance for select using(school_role()='student' and student_id=school_uid());
create policy attendance_staff on attendance using(school_role()='admin' or
 (school_role()='teacher' and exists(select from assignments x where teacher_id=school_uid() and x.section_id=attendance.section_id)));
alter table receipts enable row level security;
create policy my_receipts on receipts using(uid=school_uid());
create policy reset_receipts on receipts for delete using(school_role()='admin' or exists(
 select from posts where id=receipts.post_id and author=school_uid()));
