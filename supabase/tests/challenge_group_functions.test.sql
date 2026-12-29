begin;
\ir helpers.psql
select * from no_plan();

create function pg_temp.monday() returns date language sql stable
as $$ select date_trunc('week', now() at time zone 'utc')::date $$;
grant execute on function pg_temp.monday to public;

select pg_temp.sign_up('ann', 'ben', 'cat', 'dan', 'eve');

create temporary table codes (name text primary key, code text);
grant select, insert, update on codes to authenticated;
-- The group that this user has started, and its code.
create function pg_temp.keep_code(owner text) returns void
language plpgsql as $$
begin
  perform pg_temp.sign_in(owner);
  insert into codes (name, code)
  select owner, known.code
  from public.challenge_group_code((select id from public.challenge_groups)) as known
  on conflict (name) do update set code = excluded.code;
end;
$$;
create function pg_temp.code_of(owner text) returns text
language sql as $$ select code from codes where name = owner $$;
create function pg_temp.targets() returns setof integer
language sql as $$ select target::integer from public.challenges where week = pg_temp.monday() $$;
grant execute on function pg_temp.keep_code, pg_temp.code_of, pg_temp.targets to public;

-- Starting a group
select pg_temp.sign_in('ann');
select is(public.create_challenge_group('Owls'), 'created', 'Users can start a group');
select results_eq(
  $$ select name::text, user_id, seat::integer from public.challenge_groups
     join public.challenge_group_members on group_id = id $$,
  $$ values ('Owls', pg_temp.id('ann'), 1) $$,
  'They are in it'
);
select throws_ok(
  $$ select public.create_challenge_group('  ') $$, '23514',
  'value for domain private.display_name violates check constraint "display_name_visible"',
  'A group needs a name'
);
select throws_ok(
  'select created_at from public.challenge_groups', '42501',
  'permission denied for table challenge_groups', 'Nobody sees when a group began'
);
select throws_ok(
  'select joined_at from public.challenge_group_members', '42501',
  'permission denied for table challenge_group_members', 'Nobody sees when a member joined'
);

-- Codes
select pg_temp.keep_code('ann');
select matches(
  pg_temp.code_of('ann'), '^[0-9A-HJKMNP-TV-Z]{8}$', 'A group has a code'
);
select results_eq(
  'select code, expires_at from public.challenge_group_code((select id from public.challenge_groups))',
  $$ select pg_temp.code_of('ann'), now() + interval '7 days' $$, 'It stays the same for a week'
);
select isnt(
  (select code from public.challenge_group_code((select id from public.challenge_groups), true)),
  pg_temp.code_of('ann'), 'Members can get a new one'
);
select throws_ok(
  'select * from private.challenge_group_codes', '42501',
  'permission denied for table challenge_group_codes', 'Nobody can read the codes of other groups'
);
select throws_ok(
  'select public.challenge_group_code(null)', '42501', 'Not your group', 'A code needs a group'
);
create temporary table groups as select id from public.challenge_groups;
grant select on groups to authenticated;
select pg_temp.sign_in('eve');
select throws_ok(
  'select public.challenge_group_code((select id from groups))', '42501', 'Not your group',
  'Outsiders cannot get the code of a group'
);

-- Joining
select pg_temp.sign_in('ben');
select is(
  public.join_challenge_group(pg_temp.code_of('ann')), 'unknown_code',
  'The old code is worthless'
);
select pg_temp.keep_code('ann');
select pg_temp.sign_in('ben');
select is(
  public.join_challenge_group(' ' || lower(left(pg_temp.code_of('ann'), 4)) || '-' || right(pg_temp.code_of('ann'), 4)),
  'joined', 'A code lets others in, however they type it'
);
select is(
  public.join_challenge_group(pg_temp.code_of('ann')), 'already_in', 'Joining twice does no harm'
);
select is(public.join_challenge_group(null), 'unknown_code', 'Nothing is no code');
select pg_temp.sign_out();
update private.challenge_group_codes set expires_at = now();
select pg_temp.sign_in('cat');
select is(
  public.join_challenge_group(pg_temp.code_of('ann')), 'unknown_code', 'A code runs out'
);
select pg_temp.keep_code('ann');

-- Challenges
select public.start_challenges(pg_temp.monday());
select is(
  (select target::integer from public.challenges),
  (select 2 * case kind when 'calm_nights' then 5 else 4 end from public.challenges),
  'Each member adds to the target'
);
select public.start_challenges(pg_temp.monday());
select is((select count(*) from public.challenges), 1::bigint, 'There is one a week');
select throws_ok(
  'select public.start_challenges(pg_temp.monday() + 1)', '23514', 'Not this week',
  'A week starts on a Monday'
);
select throws_ok(
  'select public.start_challenges(pg_temp.monday() - 14)', '23514', 'Not this week',
  'A week that is over cannot start'
);
select throws_ok(
  'select public.start_challenges(pg_temp.monday() + 14)', '23514', 'Not this week',
  'A week cannot start early'
);
select throws_ok(
  'select public.start_challenges(null)', '23514', 'Not this week', 'A challenge needs a week'
);
select pg_temp.sign_out();
select is(
  (select count(distinct kind) from (
    select (array['good_nights', 'on_time_nights', 'calm_nights'])[
      ((pg_temp.monday() + 7 * weeks - date '2024-01-01') / 7) % 3 + 1] as kind
    from generate_series(0, 2) as weeks) as kinds),
  3::bigint, 'Three weeks in a row have three kinds'
);
-- From here on with a kind that everyone can count.
update public.challenges set kind = 'good_nights', target = 8;

select pg_temp.sign_in('cat');
select is(public.join_challenge_group(pg_temp.code_of('ann')), 'joined', 'A third one joins');
select results_eq('select pg_temp.targets()', array[12], 'Before the first night, the target grows');
insert into public.challenge_progress (group_id, week, user_id, nights)
select id, pg_temp.monday(), auth.uid(), 3 from public.challenge_groups;
select pg_temp.sign_in('dan');
select is(public.join_challenge_group(pg_temp.code_of('ann')), 'joined', 'A fourth one joins');
select results_eq('select pg_temp.targets()', array[12], 'Later it does not');
delete from public.challenge_group_members where user_id = auth.uid();
select pg_temp.sign_in('ann');
select results_eq('select pg_temp.targets()', array[12], 'A latecomer who leaves changes nothing');
select pg_temp.sign_in('cat');
delete from public.challenge_group_members where user_id = auth.uid();
select pg_temp.sign_in('ann');
select results_eq(
  'select pg_temp.targets()', array[8], 'Whoever leaves takes their share of the target along'
);

-- A win
select is((select is_won from public.challenges), false, 'Without enough nights there is no win');
insert into public.challenge_progress (group_id, week, user_id, nights)
select id, pg_temp.monday(), auth.uid(), 2 from public.challenge_groups;
select pg_temp.sign_in('ben');
insert into public.challenge_progress (group_id, week, user_id, nights)
select id, pg_temp.monday(), auth.uid(), 5 from public.challenge_groups;
select is((select is_won from public.challenges), false, 'Nor one night short of it');
update public.challenge_progress set nights = 6 where user_id = auth.uid();
select is((select is_won from public.challenges), true, 'The last night wins');
select throws_ok(
  'update public.challenges set is_won = true', '42501',
  'permission denied for table challenges', 'Nobody can declare a win'
);
delete from public.challenge_group_members where user_id = auth.uid();
select pg_temp.sign_in('ann');
select results_eq(
  'select is_won, target::integer from public.challenges', $$ values (true, 4) $$,
  'A win stays when somebody leaves with their nights'
);
select pg_temp.sign_in('ben');
select is(public.join_challenge_group(pg_temp.code_of('ann')), 'joined', 'Ben comes back');
select pg_temp.sign_out();
delete from public.challenge_progress;
update public.challenges set is_won = false, target = 8;
insert into public.challenge_progress (group_id, week, user_id, nights)
select id, pg_temp.monday(), pg_temp.id('ann'), 4 from public.challenge_groups;
delete from public.challenge_group_members where user_id = pg_temp.id('ben');
select is(
  (select is_won from public.challenges), true, 'A target that falls to the nights is a win too'
);
-- In a week that is closed, the target stays.
delete from public.challenges;
insert into public.challenges (group_id, week, kind, target, is_won)
select id, pg_temp.monday() - 14, 'good_nights', 8, true from public.challenge_groups;
insert into public.challenge_group_members (group_id, user_id, seat)
select id, pg_temp.id('ben'), 2 from public.challenge_groups;
delete from public.challenge_group_members where user_id = pg_temp.id('ben');
select results_eq(
  'select is_won, target::integer from public.challenges', $$ values (true, 8) $$,
  'Leaving later takes nothing away from a win'
);
delete from public.challenges;
insert into public.challenge_group_members (group_id, user_id, seat)
select id, pg_temp.id('ben'), 2 from public.challenge_groups;
insert into public.challenges
select id, pg_temp.monday(), 'good_nights', 8 from public.challenge_groups;

-- Newcomers and the last week
select pg_temp.sign_out();
insert into public.challenges
select id, pg_temp.monday() - 7, 'good_nights', 8 from public.challenge_groups;
update public.challenge_group_members set joined_at = pg_temp.monday() - 1
where user_id = pg_temp.id('ann');
update public.challenge_group_members set joined_at = pg_temp.monday()
where user_id = pg_temp.id('ben');
select results_eq(
  $$ select user_id from public.challenge_group_members order by seat $$,
  array[pg_temp.id('ann'), pg_temp.id('ben')], 'Ann and Ben are left'
);
select pg_temp.sign_in('ben');
select is(
  private.took_part((select id from public.challenge_groups), pg_temp.monday() - 7), false,
  'Newcomers have no part in the week before'
);
select is(
  private.took_part((select id from public.challenge_groups), pg_temp.monday()), true,
  'They have one in this week'
);
select throws_ok(
  $$ insert into public.challenge_progress (group_id, week, user_id, nights)
     select id, pg_temp.monday() - 14, auth.uid(), 7 from public.challenge_groups $$, '42501',
  null, 'And cannot fill in an old one'
);
select pg_temp.sign_in('ann');
select is(
  private.took_part((select id from public.challenge_groups), pg_temp.monday() - 7), true,
  'Someone who joined on the last day has a part in it'
);

-- On a Monday the last week is still open, and nobody has sent anything.
select pg_temp.sign_out();
insert into public.challenge_group_members (group_id, user_id, seat, joined_at)
select id, pg_temp.id('eve'), 3, pg_temp.monday() from public.challenge_groups;
select results_eq(
  'select target::integer from public.challenges where week = pg_temp.monday() - 7',
  case when private.is_challenge_open(pg_temp.monday() - 7) then array[4] else array[8] end,
  'A newcomer does not raise the target of the last week'
);
delete from public.challenges where week = pg_temp.monday() - 7;
select private.joined_before(pg_temp.monday() - interval '1 second', pg_temp.monday() - 7) as before,
  private.joined_before(pg_temp.monday()::timestamp at time zone 'utc', pg_temp.monday() - 7) as after
\gset
select ok(:'before'::boolean and not :'after'::boolean, 'The week ends with Sunday');
delete from public.challenge_group_members where user_id = pg_temp.id('eve');

-- Limits
select pg_temp.sign_in('ann');
select public.create_challenge_group('Second'), public.create_challenge_group('Third');
select is(
  public.create_challenge_group('Fourth'), 'too_many_groups', 'Three groups are enough'
);
select pg_temp.sign_in('eve');
select public.create_challenge_group('Eves');
select pg_temp.keep_code('eve');
select pg_temp.sign_in('ann');
select is(
  public.join_challenge_group(pg_temp.code_of('eve')), 'too_many_groups',
  'Also when joining'
);
delete from public.challenge_group_members where user_id = auth.uid()
  and group_id in (select id from public.challenge_groups where name <> 'Owls');
select pg_temp.sign_out();
select pg_temp.sign_up(variadic array(select 'member' || n from generate_series(1, 7) as n));
insert into public.challenge_group_members (group_id, user_id, seat)
select id, pg_temp.id('member' || n), n + 1
from public.challenge_groups, generate_series(1, 7) as n where name = 'Eves';
select pg_temp.sign_in('dan');
select is(public.join_challenge_group(pg_temp.code_of('eve')), 'full', 'A group has room for eight');
select pg_temp.sign_in('member3');
delete from public.challenge_group_members where user_id = auth.uid();
select pg_temp.sign_in('dan');
select is(public.join_challenge_group(pg_temp.code_of('eve')), 'joined', 'A seat can be taken again');
select is(
  (select count(*) from (
    select public.join_challenge_group('AAAAAAAA') as answer from generate_series(1, 25)) as tries
   where answer = 'too_many_tries'),
  8::bigint, 'Nobody can try out codes'
);

-- Blocks
select pg_temp.sign_in('ben');
select lives_ok(
  $$ select public.block_person(pg_temp.id('ann'), 'name') $$,
  'Members can block and report someone who is no friend'
);
select is_empty('select id from public.challenge_groups', 'Whoever blocks a member leaves the group');
select results_eq(
  'select blocked_inn_name::text, shared_names from public.friend_blocks',
  $$ values (null::text, array['Owls']) $$,
  'A block remembers the group'
);
select is(
  public.join_challenge_group(pg_temp.code_of('ann')), 'blocked',
  'They cannot join a group with someone they blocked'
);
select pg_temp.sign_in('ann');
select isnt_empty('select id from public.challenge_groups', 'The one who was blocked stays');
select is_empty('select * from public.friend_blocks', 'And is not told');
select pg_temp.sign_out();
select results_eq(
  'select shared_names from private.friend_reports', $$ values (array['Owls']) $$,
  'A report shows the name of the group'
);
select pg_temp.sign_in('ben');
select public.create_challenge_group('Bens');
select pg_temp.keep_code('ben');
select pg_temp.sign_in('ann');
select is(
  public.join_challenge_group(pg_temp.code_of('ben')), 'unknown_code',
  'Whoever was blocked cannot come after them'
);
-- The inn of someone who is no friend
select pg_temp.sign_out();
insert into public.inns (owner_id, name, areas)
values (pg_temp.id('eve'), 'Hidden', '[{"id": "lobby", "level": 1, "damage": 0}]');
select pg_temp.sign_in('dan');
select public.block_person(pg_temp.id('eve'));
select is(
  (select blocked_inn_name::text from public.friend_blocks), null,
  'A block does not show the inn of someone who is no friend'
);

-- Replaced phones
select pg_temp.sign_out();
delete from auth.sessions where id = pg_temp.id('ann');
select pg_temp.sign_in('ann');
select is_empty(
  $$ select id from public.challenge_groups union all
     select user_id from public.challenge_group_members union all
     select group_id from public.challenges union all
     select group_id from public.challenge_progress $$,
  'A phone that was replaced sees nothing'
);
select is(
  array(select distinct pg_temp.error_of(call) from unnest(array[
    $$ select public.create_challenge_group('Late') $$,
    $$ select public.join_challenge_group('AAAAAAAA') $$,
    $$ select public.challenge_group_code((select id from groups)) $$,
    $$ select public.start_challenges(pg_temp.monday()) $$
  ]) as call),
  array['42501 Not signed in'], 'And can do nothing'
);

-- Deleting an account
select pg_temp.sign_out();
insert into auth.sessions (id, user_id) values (pg_temp.id('ann'), pg_temp.id('ann'));
select pg_temp.sign_in('ann');
select lives_ok('select public.delete_account()', 'A member can delete their account');
select pg_temp.sign_out();
select is_empty(
  $$ select id from public.challenge_groups where name = 'Owls' $$,
  'The last member takes the group along'
);

select * from finish();
rollback;
