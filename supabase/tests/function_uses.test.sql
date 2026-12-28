begin;
\ir helpers.psql
select * from no_plan();

-- Uses the function as the server does, several times in a row.
create function pg_temp.use(name text, used text, user_limit int, total_limit int, times int)
returns boolean[] language sql as $$
  select array_agg(public.count_function_use(pg_temp.id(name), used, user_limit, total_limit))
  from generate_series(1, times);
$$;
grant execute on function pg_temp.use to public;

select pg_temp.sign_up('ann', 'ben', 'cat');

select pg_temp.sign_in('ann');
select throws_ok(
  $$ select public.count_function_use(pg_temp.id('ann'), 'story', 2, 9) $$, '42501',
  'permission denied for function count_function_use',
  'Users cannot call the counter'
);

set local role service_role;
select is(
  pg_temp.use('ann', 'story', 2, 9, 3), array[true, true, false],
  'A user can go up to the limit'
);
select is(pg_temp.use('ben', 'story', 2, 9, 1), array[true], 'Every user has their own limit');
select is(pg_temp.use('ann', 'other', 2, 9, 1), array[true], 'Every function has its own limit');
select is(pg_temp.use('cat', 'closed', 0, 9, 1), array[false], 'A user limit of zero allows nothing');
select is(pg_temp.use('cat', 'closed', 9, 0, 1), array[false], 'A total limit of zero allows nothing');
select is(pg_temp.use('cat', 'closed', null, 9, 1), array[false], 'A missing user limit allows nothing');
select is(pg_temp.use('cat', 'closed', 9, null, 1), array[false], 'A missing total limit allows nothing');

select is(
  pg_temp.use('cat', 'story', 9, 4, 2), array[true, false],
  'New users do not get past the total, and refused uses did not count towards it'
);
select is(
  pg_temp.use('cat', 'story', 2, 9, 2), array[true, false],
  'A use refused by the total did not count for the user'
);

select pg_temp.sign_out();
update private.function_uses set day = day - 1;
update private.function_totals set day = day - 1;
set local role service_role;
select is(
  pg_temp.use('ann', 'story', 2, 3, 3), array[true, true, false],
  'The user starts again the next day'
);
select is(
  pg_temp.use('ben', 'story', 2, 3, 2), array[true, false],
  'The total starts again the next day'
);

-- A call that began just before midnight can arrive after the first one of the
-- new day.
select pg_temp.sign_out();
update private.function_uses set day = day + 1;
update private.function_totals set day = day + 1;
set local role service_role;
select is(
  pg_temp.use('ann', 'story', 2, 9, 1), array[false], 'A late call does not reset the user'
);
select is(
  pg_temp.use('cat', 'story', 9, 3, 1), array[false], 'A late call does not reset the total'
);

select * from finish();
rollback;
