begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben');

-- What the server knows about a user, in one line.
create function pg_temp.bought(name text) returns text
language sql as $$
  select concat_ws(' ', plan, expires_at at time zone 'utc',
    (select string_agg(pack_id, ',' order by pack_id) from public.owned_packs
     where user_id = pg_temp.id(name)))
  from public.entitlements where user_id = pg_temp.id(name);
$$;
grant execute on function pg_temp.bought to service_role;

set local role service_role;
select ok(
  public.record_purchases(pg_temp.id('ann'), 'trial', '2027-01-08Z', '{spooky,moon}', '2027-01-01Z'),
  'Saves the first purchase'
);
select is(pg_temp.bought('ann'), 'trial 2027-01-08 00:00:00 moon,spooky', 'Plan and packs are there');
select is(pg_temp.bought('ben'), null, 'Nobody else gets anything');

select ok(
  public.record_purchases(pg_temp.id('ann'), 'yearly', '2028-01-08Z', '{moon,garden}', '2027-01-08Z'),
  'Saves a later answer'
);
select is(pg_temp.bought('ann'), 'yearly 2028-01-08 00:00:00 garden,moon', 'It replaces the first');

select ok(
  not public.record_purchases(pg_temp.id('ann'), null, null, '{}', '2027-01-07Z'),
  'Says that an older answer is not saved'
);
select is(pg_temp.bought('ann'), 'yearly 2028-01-08 00:00:00 garden,moon', 'An older answer changes nothing');
select ok(
  public.record_purchases(pg_temp.id('ann'), 'yearly', '2028-01-08Z', '{moon,garden}', '2027-01-08Z'),
  'The same answer may come twice'
);

select ok(
  public.record_purchases(pg_temp.id('ann'), null, null, '{}', '2027-01-09Z'),
  'Saves a refund'
);
select is(pg_temp.bought('ann'), '', 'Plan and packs are gone');

select ok(
  not public.record_purchases(pg_temp.id('gone'), 'yearly', '2028-01-08Z', '{moon}', '2027-01-08Z'),
  'A deleted user is no error'
);
select throws_ok(
  $$ select public.record_purchases(pg_temp.id('ben'), 'yearly', null, '{}', now()) $$, '23514',
  'new row for relation "entitlements" violates check constraint "entitlements_check"',
  'A plan always has an end'
);

select pg_temp.sign_in('ben');
select throws_ok(
  $$ select public.record_purchases(pg_temp.id('ben'), 'yearly', 'infinity', '{}', now()) $$, '42501',
  'permission denied for function record_purchases',
  'Users cannot give themselves a plan'
);

select * from finish();
rollback;
