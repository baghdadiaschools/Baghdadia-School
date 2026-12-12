-- Each existing session belongs to its account's sole original device.
-- Carry that binding forward without changing tokens, proofs or expiry.
lock table devices, sessions in access exclusive mode;
alter table sessions add column proof text;
update sessions s set proof=d.proof from devices d where d.uid=s.uid;
alter table sessions alter column uid set not null, alter column proof set not null;
alter table sessions drop constraint sessions_uid_fkey;
alter table devices drop constraint devices_pkey, add primary key (uid, proof);
alter table sessions
  add foreign key (uid, proof) references devices (uid, proof) on delete cascade,
  add unique (uid, proof);
