begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'cat', 'dan', 'eve');
select pg_temp.befriend('ann', 'ben');
insert into public.shared_inns (id, name) values (pg_temp.id('inn'), 'Ours');
insert into public.shared_inn_members (inn_id, user_id, seat) values
  (pg_temp.id('inn'), pg_temp.id('ann'), 1),
  (pg_temp.id('inn'), pg_temp.id('cat'), 2);
insert into public.challenge_groups (id, name) values (pg_temp.id('group'), 'Owls');
insert into public.challenge_group_members (group_id, user_id, seat) values
  (pg_temp.id('group'), pg_temp.id('ann'), 1),
  (pg_temp.id('group'), pg_temp.id('dan'), 2);

select pg_temp.sign_in('ann');
select set_eq(
  'select id from public.profiles',
  array[pg_temp.id('ann'), pg_temp.id('ben'), pg_temp.id('cat'), pg_temp.id('dan')],
  'Users see themselves, friends, their partner and group members, but no strangers'
);
select isnt_empty(
  $$ update public.profiles set display_name = 'Ann' where id = pg_temp.id('ann') returning 1 $$,
  'Users can rename themselves'
);
select is_empty(
  $$ update public.profiles set display_name = 'Gone' where id = pg_temp.id('ben') returning 1 $$,
  'Users cannot rename a friend'
);
select throws_ok(
  $$ update public.profiles set id = pg_temp.id('zoe') $$, '42501',
  'permission denied for table profiles',
  'Users cannot change their id'
);
select throws_ok(
  $$ insert into public.profiles (id) values (pg_temp.id('zoe')) $$, '42501',
  'permission denied for table profiles',
  'Users cannot add profiles'
);
select throws_ok(
  $$ delete from public.profiles $$, '42501',
  'permission denied for table profiles',
  'Users cannot delete profiles'
);
select throws_ok(
  $$ update public.profiles set display_name = '  ' $$, '23514',
  'value for domain private.display_name violates check constraint "display_name_check"',
  'A name cannot be blank'
);
select throws_ok(
  $$ update public.profiles set display_name = repeat('a', 201) $$, '23514',
  'value for domain private.display_name violates check constraint "display_name_check"',
  'A name cannot be endless'
);

select pg_temp.sign_in('eve');
select set_eq(
  'select id from public.profiles', array[pg_temp.id('eve')],
  'Someone without friends sees only themselves'
);

-- Deleting the account
select pg_temp.sign_out();
select throws_ok(
  'select public.delete_account()', '42501', 'Not signed in',
  'Deleting an account needs a signed-in user'
);
insert into public.saves (user_id, topic, payload) values (pg_temp.id('ann'), 'wallet', '{}');
insert into public.gifts (sender_id, recipient_id, kind, content_id)
values (pg_temp.id('ann'), pg_temp.id('ben'), 'present', 'candle');
insert into public.owned_packs values (pg_temp.id('ann'), 'spooky');
select pg_temp.sign_in('ann');
select lives_ok('select public.delete_account()', 'Users can delete their account');
select is_empty('select * from public.profiles', 'A deleted user sees nothing any more');
select pg_temp.sign_out();
select is_empty(
  $$ select id from auth.users where id = pg_temp.id('ann')
     union all select user_id from public.saves
     union all select id from public.gifts
     union all select user_id from public.owned_packs
     union all select user_a from public.friendships $$,
  'Nothing of a deleted user is left'
);
select results_eq(
  $$ select count(*) from auth.users
     where id in (pg_temp.id('ben'), pg_temp.id('cat'), pg_temp.id('dan'), pg_temp.id('eve')) $$,
  array[4::bigint],
  'Nobody else is deleted'
);
select set_eq(
  'select user_id from public.shared_inn_members', array[pg_temp.id('cat')],
  'The partner keeps the shared inn'
);

select * from finish();
rollback;
