begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'cat', 'eve');
select pg_temp.befriend('ann', 'cat');
insert into public.shared_inns (id, name) values
  (pg_temp.id('inn'), 'Ours'), (pg_temp.id('other'), 'Theirs');
insert into public.shared_inn_members (inn_id, user_id, seat) values
  (pg_temp.id('inn'), pg_temp.id('ann'), 1),
  (pg_temp.id('inn'), pg_temp.id('ben'), 2),
  (pg_temp.id('other'), pg_temp.id('eve'), 1);
insert into public.shared_inn_areas (inn_id, area) values
  (pg_temp.id('inn'), 'lobby'), (pg_temp.id('other'), 'lobby');
insert into public.shared_inn_decorations (inn_id, decoration_id) values
  (pg_temp.id('inn'), 'lamp'), (pg_temp.id('other'), 'lamp');

select throws_ok(
  $$ insert into public.shared_inn_members (inn_id, user_id, seat)
     values (pg_temp.id('inn'), pg_temp.id('cat'), 2) $$, '23505',
  'duplicate key value violates unique constraint "shared_inn_members_inn_id_seat_key"',
  'A shared inn has room for two'
);
select throws_ok(
  $$ insert into public.shared_inn_members (inn_id, user_id, seat)
     values (pg_temp.id('inn'), pg_temp.id('cat'), 3) $$, '23514',
  'new row for relation "shared_inn_members" violates check constraint "shared_inn_members_seat_check"',
  'A shared inn has no third seat'
);
select throws_ok(
  $$ insert into public.shared_inn_members (inn_id, user_id, seat)
     values (pg_temp.id('other'), pg_temp.id('ann'), 2) $$, '23505',
  'duplicate key value violates unique constraint "shared_inn_members_pkey"',
  'A user can be in one shared inn only'
);
select throws_ok(
  $$ insert into public.shared_inn_decorations (inn_id, decoration_id, area)
     values (pg_temp.id('inn'), 'lamp', 'lobby') $$, '23514',
  'new row for relation "shared_inn_decorations" violates check constraint "shared_inn_decorations_check"',
  'A placed decoration needs a full position'
);

select pg_temp.sign_in('ann');
select set_eq(
  'select id from public.shared_inns', array[pg_temp.id('inn')], 'Partners see only their inn'
);
select set_eq(
  'select user_id from public.shared_inn_members',
  array[pg_temp.id('ann'), pg_temp.id('ben')], 'Partners see each other'
);
select results_eq(
  'select count(*) from public.shared_inn_areas', array[1::bigint],
  'Partners see only the areas of their inn'
);
select results_eq(
  'select count(*) from public.shared_inn_decorations', array[1::bigint],
  'Partners see only the decorations of their inn'
);

-- Only functions may write.
select throws_ok(
  $$ insert into public.shared_inns (name) values ('Mine') $$, '42501',
  'permission denied for table shared_inns',
  'The app cannot add a shared inn'
);
select throws_ok(
  'update public.shared_inns set coins = 9999', '42501',
  'permission denied for table shared_inns',
  'The app cannot add coins'
);
select throws_ok('delete from public.shared_inns', '42501',
  'permission denied for table shared_inns',
  'The app cannot delete the inn');
select throws_ok(
  $$ insert into public.shared_inn_members (inn_id, user_id, seat)
     values (pg_temp.id('other'), pg_temp.id('ann'), 2) $$, '42501',
  'permission denied for table shared_inn_members',
  'Users cannot let themselves into an inn'
);
select throws_ok(
  $$ update public.shared_inn_members set inn_id = pg_temp.id('other') $$, '42501',
  'permission denied for table shared_inn_members',
  'Users cannot move to another inn'
);
select throws_ok(
  'update public.shared_inn_areas set level = 5', '42501',
  'permission denied for table shared_inn_areas',
  'The app cannot change areas'
);
select throws_ok(
  'delete from public.shared_inn_decorations', '42501',
  'permission denied for table shared_inn_decorations',
  'The app cannot remove decorations'
);

select throws_ok(
  'delete from public.shared_inn_members where user_id = auth.uid()', '42501',
  'permission denied for table shared_inn_members',
  'There is no way out, for oneself or the partner, that would lose the inn'
);

select pg_temp.sign_in('cat');
select is_empty(
  $$ select id from public.shared_inns
     union all select user_id from public.shared_inn_members
     union all select inn_id from public.shared_inn_areas
     union all select id from public.shared_inn_decorations $$,
  'Even a friend sees nothing of a shared inn'
);

-- Leaving, which is tested with the functions, and deleting an account
select pg_temp.sign_out();
delete from public.shared_inn_members where user_id = pg_temp.id('ann');
select pg_temp.sign_in('ann');
select is_empty('select id from public.shared_inns', 'Whoever is out no longer sees the inn');
select pg_temp.sign_in('ben');
select isnt_empty('select id from public.shared_inns', 'The inn stays for the partner');
select pg_temp.sign_out();
delete from public.shared_inn_members where user_id = pg_temp.id('ben');
select set_eq(
  'select inn_id from public.shared_inn_areas', array[pg_temp.id('other')],
  'An inn without anyone is deleted with all it holds, and no other inn is'
);

select * from finish();
rollback;
