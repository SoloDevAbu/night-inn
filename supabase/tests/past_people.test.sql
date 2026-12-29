begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'cat', 'dan', 'eve');
update public.profiles set display_name = initcap(names.name)
from (values ('ann'), ('ben'), ('cat'), ('dan'), ('eve')) as names (name)
where id = pg_temp.id(names.name);
insert into public.inns (owner_id, name, areas)
select pg_temp.id(owner), name, '[{"id": "lobby", "level": 1, "damage": 0}]'
from (values ('ann', 'Anns inn'), ('ben', 'Bens inn')) as inns (owner, name);

-- Friends
select pg_temp.befriend('ann', 'ben');
select pg_temp.sign_in('ann');
select is_empty('select * from public.past_people()', 'A friend is not gone');
delete from public.friendships;
prepare mine as select * from public.past_people();
select results_eq(
  'mine', $$ values (pg_temp.id('ben'), 'Ben', 'Bens inn') $$,
  'Whoever ends a friendship still sees whom it was with'
);
select pg_temp.sign_in('ben');
select results_eq(
  'mine', $$ values (pg_temp.id('ann'), 'Ann', 'Anns inn') $$, 'And so does the other one'
);
update public.profiles set display_name = 'Benny' where id = pg_temp.id('ben');
select pg_temp.sign_in('eve');
select is_empty('mine', 'Nobody else does');
select throws_ok(
  $$ select public.block_person(pg_temp.id('ben')) $$, '42501', 'Not someone you know',
  'Nor can they block them'
);
select throws_ok(
  'select * from private.past_people', '42501',
  'permission denied for table past_people', 'Nobody can read the table itself'
);

select pg_temp.sign_in('ann');
select lives_ok(
  $$ select public.block_person(pg_temp.id('ben'), 'name') $$,
  'Someone who is gone can be reported'
);
select results_eq(
  'select blocked_name::text, blocked_inn_name::text from public.friend_blocks',
  $$ values ('Ben', 'Bens inn') $$, 'Under the name that the user knew, not the new one'
);
select is_empty('mine', 'After that they are among the blocked people only');
select lives_ok(
  $$ select public.block_person(pg_temp.id('ben'), 'harassment') $$, 'Again does no harm'
);
select pg_temp.sign_in('ben');
select results_eq(
  'mine', $$ values (pg_temp.id('ann'), 'Ann', 'Anns inn') $$,
  'The one who is blocked notices nothing'
);
select lives_ok(
  $$ select public.block_person(pg_temp.id('ann')) $$, 'And can block as well'
);
select pg_temp.sign_out();
select results_eq(
  'select reported_name::text, reason from private.friend_reports',
  $$ values ('Ben', 'harassment') $$, 'The report is there once'
);

-- Groups, and a shared inn
select pg_temp.befriend('cat', 'dan');
select pg_temp.sign_in('cat');
select public.open_shared_inn('Rude inn');
select public.invite_partner(pg_temp.id('dan'));
select public.create_challenge_group('Rude group');
select pg_temp.sign_out();
insert into public.challenge_group_members (group_id, user_id, seat)
select id, pg_temp.id(member), more.seat
from public.challenge_groups, (values ('dan', 2), ('eve', 3)) as more (member, seat);
select pg_temp.sign_in('dan');
select public.join_shared_inn(pg_temp.id('cat'));
delete from public.challenge_group_members where user_id = pg_temp.id('dan');
select results_eq(
  'mine', $$ values (pg_temp.id('eve'), 'Eve', null::text) $$,
  'Whoever leaves a group sees who was in it, but not those who are still friends'
);
delete from public.friendships;
select set_eq(
  'select display_name from public.past_people()', array['Cat', 'Eve'], 'Until they part, too'
);
select public.block_person(pg_temp.id('cat'), 'name');
select results_eq(
  'select shared_names from public.friend_blocks', $$ values (array['Rude group', 'Rude inn']) $$,
  'The names of what they shared are kept'
);
select pg_temp.sign_in('eve');
select results_eq(
  'mine', $$ values (pg_temp.id('dan'), 'Dan', null::text) $$,
  'Those who stay see who left'
);
select results_eq(
  $$ select public.block_person(pg_temp.id('cat')) is not null $$, array[true],
  'Someone who is still there can be blocked as before'
);
select set_eq(
  'select display_name from public.past_people()', array['Dan'],
  'And leaving the group because of that adds nobody'
);

-- The end
select pg_temp.sign_out();
update private.past_people set parted_on = parted_on - 30;
select pg_temp.sign_in('eve');
select isnt_empty('mine', 'People stay for 30 days');
select pg_temp.sign_out();
update private.past_people set parted_on = parted_on - 1;
select pg_temp.sign_in('eve');
select is_empty('mine', 'And not longer');
select throws_ok(
  $$ select public.block_person(pg_temp.id('dan')) $$, '42501', 'Not someone you know',
  'Then they cannot be blocked any more'
);
select pg_temp.sign_out();
select pg_temp.befriend('ann', 'eve');
delete from public.friendships;
select results_eq(
  $$ select count(*) from private.past_people
    where (user_id, person_id) = (pg_temp.id('eve'), pg_temp.id('ann')) $$,
  array[1::bigint], 'Eve remembers Ann'
);
delete from auth.users where id = pg_temp.id('ann');
select is_empty(
  $$ select from private.past_people where pg_temp.id('ann') in (user_id, person_id) $$,
  'Nobody is remembered once their account is deleted'
);

select * from finish();
rollback;
