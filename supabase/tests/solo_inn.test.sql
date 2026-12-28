begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'eve');
select pg_temp.befriend('ann', 'ben');

select pg_temp.sign_in('ann');
select lives_ok(
  $$ insert into public.inns (owner_id, name, areas, updated_at)
     values (pg_temp.id('ann'), 'The Snore', '[{"id": "lobby"}]', '2020-01-01') $$,
  'Users can save their inn'
);
select results_eq(
  $$ insert into public.inns (owner_id, name, areas)
     values (pg_temp.id('ann'), 'The Yawn', '[]')
     on conflict (owner_id) do update
       set owner_id = excluded.owner_id, name = excluded.name, areas = excluded.areas
     returning name::text, updated_at $$,
  $$ values ('The Yawn', now()) $$,
  'Saving again replaces it, at the time of the server'
);
select throws_ok(
  $$ insert into public.inns (owner_id, name, areas) values (pg_temp.id('ben'), 'Mine', '[]') $$,
  '42501',
  'new row violates row-level security policy for table "inns"',
  'Users cannot save an inn for someone else'
);
select throws_ok(
  $$ update public.inns set owner_id = pg_temp.id('ben') $$, '42501',
  'new row violates row-level security policy for table "inns"',
  'Users cannot give their inn to someone else'
);
select throws_ok(
  $$ update public.inns set areas = '{}' $$, '23514',
  'new row for relation "inns" violates check constraint "inns_areas_check"',
  'Areas must be a list'
);
select throws_ok(
  $$ update public.inns set guests = to_jsonb(array[repeat('a', 20000)]) $$, '23514',
  'new row for relation "inns" violates check constraint "inns_guests_check"',
  'An inn cannot be used to store large data'
);
select lives_ok(
  $$ insert into public.saves (user_id, topic, payload)
     values (pg_temp.id('ann'), 'wallet', '{"coins": 5}')
     on conflict (user_id, topic) do update
       set user_id = excluded.user_id, topic = excluded.topic, payload = excluded.payload $$,
  'Users can back up their game'
);
select throws_ok(
  $$ insert into public.saves (user_id, topic, payload)
     values (pg_temp.id('ann'), 'transcripts', '{}') $$, '23514',
  'new row for relation "saves" violates check constraint "saves_topic_check"',
  'Only the known topics can be backed up'
);
select throws_ok(
  $$ insert into public.saves (user_id, topic, payload)
     values (pg_temp.id('ben'), 'wallet', '{}') $$, '42501',
  'new row violates row-level security policy for table "saves"',
  'Users cannot write the backup of someone else'
);

select pg_temp.sign_in('ben');
select results_eq(
  'select name::text from public.inns', array['The Yawn'], 'Friends can visit the inn'
);
select is_empty(
  $$ update public.inns set name = 'Wrecked' returning 1 $$, 'Friends cannot change it'
);
select is_empty('delete from public.inns returning 1', 'Friends cannot delete it');
select is_empty('select * from public.saves', 'Friends cannot see the backup');
select is_empty(
  $$ update public.saves set payload = '{}' returning 1 $$, 'Friends cannot change the backup'
);
select is_empty('delete from public.saves returning 1', 'Friends cannot delete the backup');

select pg_temp.sign_in('eve');
select is_empty('select * from public.inns', 'Strangers cannot visit the inn');
select is_empty('select * from public.saves', 'Strangers cannot see the backup');

select * from finish();
rollback;
