begin;
\ir helpers.psql
select * from no_plan();

-- The Monday of this week.
create function pg_temp.monday() returns date language sql stable
as $$ select date_trunc('week', now() at time zone 'utc')::date $$;
grant execute on function pg_temp.monday to public;

select pg_temp.sign_up('ann', 'ben', 'cat', 'eve');
insert into public.challenge_groups (id, name) values
  (pg_temp.id('group'), 'Owls'), (pg_temp.id('other'), 'Bats');
insert into public.challenge_group_members (group_id, user_id, seat) values
  (pg_temp.id('group'), pg_temp.id('ann'), 1),
  (pg_temp.id('group'), pg_temp.id('ben'), 2),
  -- Has not sent any progress yet.
  (pg_temp.id('group'), pg_temp.id('cat'), 3),
  (pg_temp.id('other'), pg_temp.id('eve'), 1);
insert into public.challenges (group_id, week, kind, target)
select pg_temp.id(name), pg_temp.monday() + days, 'good_nights', 10
from unnest(array['group', 'other']) as name, unnest(array[-14, 0, 14]) as days;
insert into public.challenge_progress (group_id, week, user_id, nights) values
  (pg_temp.id('group'), pg_temp.monday(), pg_temp.id('ben'), 3),
  (pg_temp.id('other'), pg_temp.monday(), pg_temp.id('eve'), 2),
  (pg_temp.id('group'), pg_temp.monday() - 14, pg_temp.id('ann'), 4);

select throws_ok(
  $$ insert into public.challenges values
     (pg_temp.id('group'), pg_temp.monday() + 1, 'good_nights', 10) $$, '23514',
  'new row for relation "challenges" violates check constraint "challenges_week_check"',
  'A week starts on a Monday'
);
select throws_ok(
  $$ insert into public.challenge_group_members (group_id, user_id, seat)
     values (pg_temp.id('group'), pg_temp.id('eve'), 2) $$, '23505',
  'duplicate key value violates unique constraint "challenge_group_members_group_id_seat_key"',
  'Two members cannot have the same seat'
);
select throws_ok(
  $$ insert into public.challenge_group_members (group_id, user_id, seat)
     values (pg_temp.id('group'), pg_temp.id('eve'), 9) $$, '23514',
  'new row for relation "challenge_group_members" violates check constraint "challenge_group_members_seat_check"',
  'A group has eight seats'
);

select pg_temp.sign_in('ann');
select set_eq(
  'select id from public.challenge_groups', array[pg_temp.id('group')],
  'Members see only their groups'
);
select set_eq(
  'select user_id from public.challenge_group_members',
  array[pg_temp.id('ann'), pg_temp.id('ben'), pg_temp.id('cat')], 'Members see each other'
);
select set_eq(
  'select group_id from public.challenges', array[pg_temp.id('group')],
  'Members see only their challenges'
);
select set_eq(
  'select user_id from public.challenge_progress',
  array[pg_temp.id('ann'), pg_temp.id('ben')], 'Members see only the progress of their group'
);

-- Progress
select lives_ok(
  $$ insert into public.challenge_progress (group_id, week, user_id, nights)
     values (pg_temp.id('group'), pg_temp.monday(), pg_temp.id('ann'), 2)
     on conflict (group_id, week, user_id) do update
       set group_id = excluded.group_id, week = excluded.week,
           user_id = excluded.user_id, nights = excluded.nights $$,
  'Members can send their progress'
);
select isnt_empty(
  $$ update public.challenge_progress set nights = 3
     where user_id = auth.uid() and week = pg_temp.monday() returning 1 $$,
  'Members can update their progress'
);
select throws_ok(
  $$ update public.challenge_progress set nights = 8
     where user_id = auth.uid() and week = pg_temp.monday() $$, '23514',
  'new row for relation "challenge_progress" violates check constraint "challenge_progress_nights_check"',
  'A week has seven nights'
);
select is_empty(
  $$ update public.challenge_progress set nights = 0
     where user_id = pg_temp.id('ben') returning 1 $$,
  'Members cannot change the progress of others'
);
select throws_ok(
  $$ update public.challenge_progress set user_id = pg_temp.id('ben')
     where user_id = auth.uid() and week = pg_temp.monday() $$, '42501',
  'new row violates row-level security policy for table "challenge_progress"',
  'Members cannot pass their progress on to others'
);
select throws_ok(
  $$ insert into public.challenge_progress (group_id, week, user_id, nights)
     values (pg_temp.id('group'), pg_temp.monday(), pg_temp.id('cat'), 7) $$, '42501',
  'new row violates row-level security policy for table "challenge_progress"',
  'Members cannot add progress for another member'
);
select throws_ok(
  $$ insert into public.challenge_progress (group_id, week, user_id, nights)
     values (pg_temp.id('other'), pg_temp.monday(), pg_temp.id('ann'), 7) $$, '42501',
  'new row violates row-level security policy for table "challenge_progress"',
  'Outsiders cannot take part'
);
select is_empty(
  $$ update public.challenge_progress set nights = 7
     where week = pg_temp.monday() - 14 returning 1 $$,
  'A week that is over cannot be changed'
);
select throws_ok(
  $$ insert into public.challenge_progress (group_id, week, user_id, nights)
     values (pg_temp.id('group'), pg_temp.monday() + 14, pg_temp.id('ann'), 7) $$, '42501',
  'new row violates row-level security policy for table "challenge_progress"',
  'A future week cannot be filled in'
);
select throws_ok(
  'delete from public.challenge_progress', '42501',
  'permission denied for table challenge_progress',
  'Progress cannot be deleted'
);

-- Only functions may do the rest.
select throws_ok(
  $$ insert into public.challenge_groups (name) values ('Mine') $$, '42501',
  'permission denied for table challenge_groups',
  'The app cannot add a group'
);
select throws_ok(
  $$ insert into public.challenge_group_members (group_id, user_id, seat)
     values (pg_temp.id('other'), pg_temp.id('ann'), 2) $$, '42501',
  'permission denied for table challenge_group_members',
  'Users cannot let themselves into a group'
);
select throws_ok(
  'update public.challenges set target = 1', '42501',
  'permission denied for table challenges',
  'The app cannot make it easier'
);
select is_empty(
  $$ delete from public.challenge_group_members where user_id = pg_temp.id('ben') returning 1 $$,
  'Members cannot throw each other out'
);

-- Leaving
select isnt_empty(
  'delete from public.challenge_group_members where user_id = auth.uid() returning 1',
  'Members can leave'
);
select is_empty('select * from public.challenge_progress', 'Whoever left sees nothing any more');
select pg_temp.sign_in('ben');
select set_eq(
  'select user_id from public.challenge_progress', array[pg_temp.id('ben')],
  'The progress of whoever left is gone'
);
delete from public.challenge_group_members where user_id = auth.uid();
select pg_temp.sign_in('cat');
delete from public.challenge_group_members where user_id = auth.uid();
select pg_temp.sign_out();
select set_eq(
  'select id from public.challenge_groups', array[pg_temp.id('other')],
  'A group without members is deleted, and no other group is'
);

-- The edges of a week
select results_eq(
  $$ select private.is_challenge_open((now() at time zone 'utc')::date + days)
     from unnest(array[2, 1, -8, -9]) as days $$,
  array[false, true, true, false],
  'Progress counts from a day before the week to two days after it'
);

select * from finish();
rollback;
