-- Run once as the migration owner after migration 004. Provision a separate
-- login out of band and grant only baghdadia_runtime to it.
begin;
create role baghdadia_runtime nologin nosuperuser nocreatedb nocreaterole nobypassrls;
grant usage on schema public, school_preview to baghdadia_runtime;
grant select, insert, update, delete on devices, sessions, attempts, assignments, classes, terms, years,
  sections, subjects, calendar, lessons, files, receipts, second_factors to baghdadia_runtime;
grant select, insert, update on accounts, posts, grades, attendance, schedules, usage_daily to baghdadia_runtime;
grant select, insert on conversations, messages to baghdadia_runtime;
grant update(seen) on messages to baghdadia_runtime;
grant insert on audit to baghdadia_runtime;
grant select(id,actor,action,created) on audit to baghdadia_runtime;
grant usage on all sequences in schema public to baghdadia_runtime;
grant select on all tables in schema school_preview to baghdadia_runtime;
grant insert, update, delete on school_preview.guest_sessions to baghdadia_runtime;
grant update(day) on school_preview.lessons, school_preview.grades, school_preview.attendance to baghdadia_runtime;
grant update(month) on school_preview.schedules to baghdadia_runtime;
grant update(due) on school_preview.posts to baghdadia_runtime;
commit;
