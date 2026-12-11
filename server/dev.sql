begin;
insert into years(name) values ('2026–2027') on conflict do nothing;
insert into classes(name) values ('السادس') on conflict do nothing;
insert into subjects(name) values ('الرياضيات'),('English'),('العلوم') on conflict do nothing;
insert into sections(name,year_id,class_id)
select t.n,y.id,c.id from years y cross join classes c cross join (values ('أ'),('ب')) t(n)
where y.name='2026–2027' and c.name='السادس' on conflict do nothing;
insert into terms(name,year_id) select 'الفصل الأول',id from years where name='2026–2027' on conflict do nothing;
commit;
