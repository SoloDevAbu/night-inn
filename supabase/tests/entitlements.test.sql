begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben');
select pg_temp.befriend('ann', 'ben');

set local role service_role;
select lives_ok(
  $$ insert into public.entitlements (user_id, plan, expires_at)
     values (pg_temp.id('ann'), 'yearly', now() + interval '1 year')
     on conflict (user_id) do update set plan = excluded.plan $$,
  'The server can write plans'
);
select lives_ok(
  $$ insert into public.owned_packs values (pg_temp.id('ann'), 'spooky') $$,
  'The server can write packs'
);
select throws_ok(
  $$ update public.entitlements set expires_at = null $$, '23514',
  'new row for relation "entitlements" violates check constraint "entitlements_check"',
  'A plan always has an end'
);

select pg_temp.sign_in('ann');
select results_eq(
  'select plan from public.entitlements', array['yearly'], 'Users see their own plan'
);
select results_eq(
  'select pack_id::text from public.owned_packs', array['spooky'], 'Users see their own packs'
);
select throws_ok(
  $$ update public.entitlements set expires_at = 'infinity' $$, '42501',
  'permission denied for table entitlements',
  'Users cannot extend their plan'
);
select throws_ok(
  'delete from public.entitlements', '42501',
  'permission denied for table entitlements',
  'Users cannot delete their plan'
);

select pg_temp.sign_in('ben');
select is_empty('select * from public.entitlements', 'Friends do not see the plan');
select is_empty('select * from public.owned_packs', 'Friends do not see the packs');
select throws_ok(
  $$ insert into public.entitlements (user_id, plan, expires_at)
     values (pg_temp.id('ben'), 'yearly', now()) $$, '42501',
  'permission denied for table entitlements',
  'Users cannot give themselves a plan'
);
select throws_ok(
  $$ insert into public.owned_packs values (pg_temp.id('ben'), 'spooky') $$, '42501',
  'permission denied for table owned_packs',
  'Users cannot give themselves a pack'
);

select * from finish();
rollback;
