begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben');

select pg_temp.sign_in('ann');
select throws_ok(
  $$ select public.count_function_use(pg_temp.id('ann'), 'story', 2) $$, '42501',
  'permission denied for function count_function_use',
  'Users cannot call the counter'
);

set local role service_role;
select results_eq(
  $$ select public.count_function_use(pg_temp.id('ann'), 'story', 2) from generate_series(1, 3) $$,
  array[true, true, false], 'Uses are allowed up to the limit'
);
select ok(
  public.count_function_use(pg_temp.id('ben'), 'story', 2), 'Every user has their own limit'
);
select ok(
  public.count_function_use(pg_temp.id('ann'), 'other', 2), 'Every function has its own limit'
);
select ok(
  not public.count_function_use(pg_temp.id('ben'), 'closed', 0), 'A limit of zero allows nothing'
);

select pg_temp.sign_out();
update private.function_uses set day = day - 1;
set local role service_role;
select results_eq(
  $$ select public.count_function_use(pg_temp.id('ann'), 'story', 2) from generate_series(1, 3) $$,
  array[true, true, false], 'The count starts again the next day'
);

select * from finish();
rollback;
