begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'eve');
select pg_temp.befriend('ann', 'ben');

select pg_temp.sign_in('ann');
select lives_ok(
  $$ insert into public.inns (owner_id, name, areas, updated_at)
     values (pg_temp.id('ann'), 'The Snore', '[{"id": "lobby", "level": 2, "damage": 100}]', '2020-01-01') $$,
  'Users can save their inn'
);
select results_eq(
  $$ insert into public.inns (owner_id, name, areas)
     values (pg_temp.id('ann'), 'The Yawn', '[]')
     on conflict (owner_id) do update
       set owner_id = excluded.owner_id, name = excluded.name, areas = excluded.areas
     returning name::text $$,
  $$ values ('The Yawn') $$,
  'Saving again replaces it'
);
select throws_ok(
  'select updated_at from public.inns', '42501',
  'permission denied for table inns',
  'Nobody sees when an inn changed, which can be when its owner woke up'
);
select pg_temp.sign_out();
select results_eq(
  $$ select updated_at from public.inns where owner_id = pg_temp.id('ann') $$,
  'select now()',
  'It is saved at the time of the server'
);
select pg_temp.sign_in('ann');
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
select lives_ok(
  $$ update public.inns set
       decorations = '[{"decoration_id": "lamp", "area": "lobby", "x": 0, "y": 999}]',
       guests = '["sleepy_ghost", "owl-2"]' $$,
  'An inn holds decorations and guests'
);
select is_empty(
  $$ select areas from unnest(array[
       '{}', '"text"', 'null', '["lobby"]', '[null]', '[[]]', '[{}]',
       '[{"id": "lobby", "level": 1}]',
       '[{"id": "attic", "level": 1, "damage": 0}]',
       '[{"id": "lobby", "level": 6, "damage": 0}]',
       '[{"id": "lobby", "level": "1", "damage": 0}]',
       '[{"id": "lobby", "level": 1, "damage": 101}]',
       '[{"id": "lobby", "level": 1, "damage": 0.5}]',
       '[{"id": "lobby", "level": 1, "damage": 0, "transcript": "Hello"}]',
       '[{"id": "lobby", "level": 1, "damage": 0}, {"transcript": "Hello"}]'
     ]) as areas
     where pg_temp.error_of(format('update public.inns set areas = %L', areas))
       is distinct from '23514 new row for relation "inns" violates check constraint "inns_areas_check"' $$,
  'Areas hold nothing but areas'
);
select is_empty(
  $$ select decorations from unnest(array[
       '{}', 'null', '["lamp"]', '[{}]',
       '[{"decoration_id": "Hello Ben", "area": "lobby", "x": 1, "y": 1}]',
       '[{"decoration_id": "lamp", "area": "attic", "x": 1, "y": 1}]',
       '[{"decoration_id": "lamp", "area": "lobby", "x": -1, "y": 1}]',
       '[{"decoration_id": "lamp", "area": "lobby", "x": 1, "y": 1000}]',
       '[{"decoration_id": "lamp", "area": "lobby", "x": "1", "y": 1}]',
       '[{"decoration_id": "lamp", "area": "lobby", "x": 1, "y": "1"}]',
       '[{"decoration_id": "lamp", "area": "lobby", "x": 1}]',
       '[{"decoration_id": "lamp", "area": "lobby", "x": 1, "y": 1, "audio": "UklGRg=="}]'
     ]) as decorations
     where pg_temp.error_of(format('update public.inns set decorations = %L', decorations))
       is distinct from '23514 new row for relation "inns" violates check constraint "inns_decorations_check"' $$,
  'Decorations hold nothing but decorations'
);
select is_empty(
  $$ select guests from unnest(array[
       '{}', 'null', '[1]', '[null]', '[["ghost"]]', '[{"id": "ghost"}]', '["Hello Ben"]'
     ]) as guests
     where pg_temp.error_of(format('update public.inns set guests = %L', guests))
       is distinct from '23514 new row for relation "inns" violates check constraint "inns_guests_check"' $$,
  'Guests hold nothing but ids'
);
select set_eq(
  $$ select pg_temp.error_of(format(
       'update public.inns set %I = %L', col, '[' || repeat(item || ',', 3000) || item || ']'
     )) from (values
       ('areas', '{"id": "lobby", "level": 1, "damage": 0}'),
       ('decorations', '{"decoration_id": "lamp", "area": "lobby", "x": 1, "y": 1}'),
       ('guests', '"ghost"')
     ) as lists (col, item) $$,
  array[
    '23514 new row for relation "inns" violates check constraint "inns_areas_check"',
    '23514 new row for relation "inns" violates check constraint "inns_decorations_check"',
    '23514 new row for relation "inns" violates check constraint "inns_guests_check"'
  ],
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

select is_empty(
  $$ select payload from unnest(array[
       '[]', '"text"', 'null', jsonb_build_object('a', repeat('a', 262144))::text
     ]) as payload
     where pg_temp.error_of(format('update public.saves set payload = %L', payload))
       is distinct from '23514 new row for relation "saves" violates check constraint "saves_payload_check"' $$,
  'A backup is an object of limited size'
);
select results_eq(
  $$ update public.saves set updated_at = '2020-01-01' returning updated_at $$,
  'select now()', 'A backup has the time of the server'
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
select is_empty('select owner_id from public.inns', 'Strangers cannot visit the inn');
select is_empty('select * from public.saves', 'Strangers cannot see the backup');

-- Signed out by another phone, but the token is still valid.
select pg_temp.sign_out();
delete from auth.sessions where user_id = pg_temp.id('ann');
select pg_temp.sign_in('ann');
select throws_ok(
  $$ insert into public.saves (user_id, topic, payload)
     values (pg_temp.id('ann'), 'streak', '{}') $$, '42501',
  'new row violates row-level security policy "Only while signed in" for table "saves"',
  'A phone that was signed out cannot add to the backup'
);
select throws_ok(
  $$ insert into public.saves (user_id, topic, payload)
     values (pg_temp.id('ann'), 'wallet', '{"coins": 2}')
     on conflict (user_id, topic) do update set payload = excluded.payload $$, '42501',
  'new row violates row-level security policy "Only while signed in" for table "saves"',
  'A phone that was signed out cannot replace the backup'
);
select throws_ok(
  $$ insert into public.inns (owner_id, name, areas)
     values (pg_temp.id('ann'), 'Old', '[]')
     on conflict (owner_id) do update set name = excluded.name $$, '42501',
  'new row violates row-level security policy "Only while signed in" for table "inns"',
  'A phone that was signed out cannot replace the inn'
);
select is_empty('select * from public.saves', 'Nor can it read the backup');
select is_empty('delete from public.saves returning 1', 'Nor delete it');

select * from finish();
rollback;
