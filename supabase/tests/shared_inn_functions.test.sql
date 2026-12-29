begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'cat', 'eve');
select pg_temp.befriend('ann', 'ben');
select pg_temp.befriend('ann', 'cat');
select pg_temp.befriend('ben', 'cat');

create function pg_temp.version() returns integer
language sql as $$ select version from public.shared_inns $$;
create function pg_temp.today() returns date
language sql as $$ select (now() at time zone 'utc')::date $$;
grant execute on function pg_temp.version, pg_temp.today to public;

-- Opening
select pg_temp.sign_in('ann');
select is(public.invite_partner(pg_temp.id('ben')), 'no_inn', 'First there has to be an inn');
select public.open_shared_inn('Ours');
select public.open_shared_inn('Again');
select results_eq(
  'select name::text, coins, version from public.shared_inns', $$ values ('Ours', 0, 0) $$,
  'A user can open one inn'
);
select set_eq(
  'select area::text, level::integer, damage::integer from public.shared_inn_areas',
  $$ values ('lobby', 1, 0), ('bedrooms', 1, 0) $$, 'It has the first two areas'
);
select throws_ok(
  'select created_at from public.shared_inns', '42501',
  'permission denied for table shared_inns', 'Nobody sees when an inn opened'
);
select throws_ok(
  'select joined_at from public.shared_inn_members', '42501',
  'permission denied for table shared_inn_members', 'Nobody sees when the partner came'
);

-- Inviting
select is(public.invite_partner(pg_temp.id('eve')), 'not_friends', 'Partners are friends');
select is(public.invite_partner(pg_temp.id('ann')), 'not_friends', 'Nobody is their own partner');
select is(public.invite_partner(null), 'not_friends', 'Somebody has to be asked');
select is(public.invite_partner(pg_temp.id('cat')), 'invited', 'Users can ask a friend');
select is(public.invite_partner(pg_temp.id('ben')), 'invited', 'And then another one instead');
select throws_ok(
  $$ insert into public.shared_inn_invitations values
     ((select id from public.shared_inns), pg_temp.id('ann'), pg_temp.id('eve')) $$, '42501',
  'permission denied for table shared_inn_invitations', 'There is no way around the function'
);
select pg_temp.sign_in('cat');
select is_empty('select * from public.shared_inn_invitations', 'Only one is asked at a time');
select is(
  public.join_shared_inn(pg_temp.id('ann')), 'gone', 'Nobody can join without an invitation'
);
select is_empty(
  'delete from public.shared_inn_invitations returning 1',
  'Others cannot take an invitation away'
);
select pg_temp.sign_in('ben');
select results_eq(
  'select inviter_id from public.shared_inn_invitations', array[pg_temp.id('ann')],
  'Whoever is asked sees by whom'
);
select isnt_empty(
  'delete from public.shared_inn_invitations returning 1', 'They can say no'
);
select is(public.join_shared_inn(pg_temp.id('ann')), 'gone', 'After that they cannot join');

-- Joining
select pg_temp.sign_in('ann');
select public.invite_partner(pg_temp.id('ben'));
select pg_temp.sign_in('ben');
select public.open_shared_inn('Bens');
select public.give_shared_coins(pg_temp.id('bens'), 700);
select public.save_shared_area(0, 0, 'garden', 1, 0);
select public.save_shared_area(1, 0, 'bedrooms', 2, 0);
select public.save_shared_decoration(2, 0, pg_temp.id('clock'), 'clock', 'lobby', 1, 1);
select is(public.join_shared_inn(pg_temp.id('ann')), 'joined', 'They can say yes');
select is(public.join_shared_inn(pg_temp.id('ann')), 'joined', 'Saying it twice does no harm');
select results_eq(
  'select name::text from public.shared_inns', array['Ours'], 'They share the inn now'
);
select set_eq(
  'select user_id, seat::integer from public.shared_inn_members',
  $$ values (pg_temp.id('ann'), 1), (pg_temp.id('ben'), 2) $$, 'Both are in it'
);
select is(public.invite_partner(pg_temp.id('cat')), 'full', 'There is no room for a third');
select pg_temp.sign_out();
select results_eq(
  'select name::text from public.shared_inns', array['Ours'], 'The inn that Ben had alone is gone'
);
select is_empty('select * from public.shared_inn_invitations', 'And so is the invitation');
select results_eq(
  'select coins, version from public.shared_inns', $$ values (700, 4) $$,
  'But his coins came along, and both apps have to look again'
);
select set_eq(
  'select area::text, level::integer from public.shared_inn_areas',
  $$ values ('lobby', 1), ('bedrooms', 2), ('garden', 1) $$, 'And the better rooms'
);
select results_eq(
  'select id, area::text from public.shared_inn_decorations',
  $$ values (pg_temp.id('clock'), null::text) $$, 'And his clock, in storage'
);
-- The rest starts from a plain inn.
delete from public.shared_inn_decorations;
delete from public.shared_inn_areas where area = 'garden';
update public.shared_inn_areas set level = 1;
update public.shared_inns set coins = 0, version = 0;

-- Coins
select pg_temp.sign_in('ann');
select is(public.give_shared_coins(pg_temp.id('pay'), 200), true, 'Partners can put coins in');
select is(public.give_shared_coins(pg_temp.id('pay'), 200), true, 'Sending them again is fine');
select results_eq('select coins from public.shared_inns', array[200], 'And counts once');
select throws_ok(
  'select public.give_shared_coins(null, 5)', '23502', null, 'A payment needs an id'
);
select throws_ok(
  'select public.give_shared_coins(pg_temp.id(''a''), -5)', '23514', 'Not an amount', 'But not take them out'
);
select throws_ok(
  'select public.give_shared_coins(pg_temp.id(''a''), null)', '23514', 'Not an amount', 'Nothing is not an amount'
);
select pg_temp.sign_in('cat');
select is(public.give_shared_coins(pg_temp.id('cats'), 5), false, 'Without a shared inn there is no purse');

-- Building
select pg_temp.sign_in('ben');
select is(public.save_shared_area(0, 150, 'kitchen', 1, 0), 'saved', 'Partners can open an area');
select results_eq(
  'select coins, version from public.shared_inns', $$ values (50, 1) $$, 'It is paid for'
);
select is(
  public.save_shared_area(0, 150, 'kitchen', 1, 0), 'changed',
  'The same step again is not made twice'
);
select is(public.save_shared_area(1, 51, 'lobby', 2, 0), 'not_enough_coins', 'Coins run out');
select is(public.save_shared_area(1, 50, 'lobby', 2, 0), 'saved', 'An upgrade');
select results_eq(
  $$ select coins, version, level::integer from public.shared_inns, public.shared_inn_areas
     where area = 'lobby' $$, $$ values (0, 2, 2) $$, 'It is saved'
);
select is(
  array(select distinct pg_temp.error_of(format(
    'select public.save_shared_area(2, 0, %L, %s, %s)', area, level, damage))
    from (values
      ('lobby', '1', '0'), ('lobby', '4', '0'), ('lobby', '2', '10'), ('lobby', '2', '-1'),
      ('lobby', '2', 'null'), ('lobby', 'null', '0'), ('tower', '2', '0'), ('tower', '1', '5')
    ) as bad (area, level, damage)),
  array['23514 Not a step forward'], 'Nobody can take away what is built, or skip a step'
);
select throws_ok(
  $$ select public.save_shared_area(2, 0, 'cellar', 1, 0) $$, '23514',
  'value for domain private.area_id violates check constraint "area_id_check"',
  'An area has to exist'
);
select is(
  array(select distinct pg_temp.error_of(format(
    $$ select public.save_shared_area(2, %s, 'lobby', 3, 0) $$, price))
    from unnest(array['-1', 'null', '100001']) as price),
  array['23514 Not a price'], 'Prices make sense'
);
select is(
  public.save_shared_area(null, 0, 'lobby', 3, 0), 'changed', 'The app has to say what it saw'
);
select results_eq(
  'select coins, version from public.shared_inns', $$ values (0, 2) $$,
  'A step that fails costs nothing'
);

-- Decorating
select is(
  public.save_shared_decoration(2, 0, pg_temp.id('lamp'), 'lamp'), 'saved', 'A new piece'
);
select is(
  public.save_shared_decoration(3, 0, pg_temp.id('lamp'), 'lamp', 'lobby', 3, 1), 'saved',
  'It can be placed'
);
select results_eq(
  'select id, area::text, x::integer, y::integer from public.shared_inn_decorations',
  $$ values (pg_temp.id('lamp'), 'lobby', 3, 1) $$, 'There it stands'
);
select is(
  array(select distinct pg_temp.error_of(format(
    'select public.save_shared_decoration(4, 0, pg_temp.id(%L), %s)', piece, rest))
    from (values
      ('lamp', $$'rug', 'lobby', 1, 1$$), ('new', $$'rug', 'tower', 1, 1$$),
      ('new', $$'rug', 'lobby', 100, 1$$), ('new', $$'rug', 'lobby', 1, -1$$)
    ) as bad (piece, rest))
  <@ array['23514 Not your decoration', '23514 Not an open area', '23514 Not a place'],
  true, 'It keeps what it is, and stands in an open area'
);
select pg_temp.sign_in('cat');
select is(public.save_shared_area(0, 0, 'lobby', 1, 0), 'gone', 'Outsiders have nothing to change');
select public.open_shared_inn('Cats');
select throws_ok(
  $$ select public.save_shared_decoration(0, 0, pg_temp.id('lamp'), 'lamp') $$, '23514',
  'Not your decoration', 'Nobody can take a piece from another inn'
);

-- Nights
select pg_temp.sign_in('ann');
select is(public.add_shared_night(pg_temp.today(), 15, 5, 0), true, 'A good night pays');
select is(public.add_shared_night(pg_temp.today(), 15, 5, 0), false, 'Once');
select results_eq(
  'select coins, version from public.shared_inns', $$ values (15, 4) $$,
  'With nothing to mend, the rooms are as they were'
);
select pg_temp.sign_in('ben');
select is(public.add_shared_night(pg_temp.today(), 0, 0, 10), true, 'A bad one of the partner');
select is(
  (select sum(damage) from public.shared_inn_areas), 10::bigint, 'It breaks something in one area'
);
select is((select version from public.shared_inns), 5, 'And the app has to look again');
select is(
  public.add_shared_night(pg_temp.today() - 2, 15, 5, 0), false,
  'Nights before moving in do not count'
);
select is(
  array(select distinct pg_temp.error_of(format(
    'select public.add_shared_night(pg_temp.today() + %s, %s, %s, %s)', days, earned, mended, broken))
    from (values
      ('2', '1', '0', '0'), ('-9', '1', '0', '0'), ('0', '101', '0', '0'), ('0', '-1', '0', '0'),
      ('0', '0', '41', '0'), ('0', '0', '0', '41'), ('0', 'null', '0', '0'), ('null::integer', '1', '0', '0')
    ) as bad (days, earned, mended, broken)),
  array['23514 Not a night'], 'Nights make sense'
);
select throws_ok(
  'select * from private.shared_inn_nights', '42501',
  'permission denied for table shared_inn_nights', 'Nobody can look up the nights'
);
select pg_temp.sign_out();
delete from private.shared_inn_nights;
update public.shared_inn_areas set damage = 78
where inn_id = (select id from public.shared_inns where name = 'Ours');
select pg_temp.sign_in('ben');
select public.add_shared_night(pg_temp.today(), 0, 0, 40);
select is(
  (select max(damage)::integer from public.shared_inn_areas), 80,
  'Some of every area stays standing'
);
select public.add_shared_night(pg_temp.today() - 1, 0, 30, 0);
select is(
  (select min(damage)::integer from public.shared_inn_areas), 50,
  'A good night mends the worst area'
);
select is(
  public.save_shared_area(pg_temp.version(), 0, area, level, 20), 'saved',
  'A part can be repaired'
) from public.shared_inn_areas where damage = 50;

-- Going separate ways
create temporary table before as
  select area::text, level, damage from public.shared_inn_areas;
grant select on before to authenticated;
select public.leave_partner();
select results_eq(
  'select name::text, coins, version from public.shared_inns', $$ values ('Ours', 7, 9) $$,
  'Whoever leaves gets a copy, and half of the coins'
);
select set_eq(
  'select area::text, level, damage from public.shared_inn_areas', 'select * from before',
  'With all areas'
);
select results_eq(
  'select decoration_id::text, area::text, x::integer from public.shared_inn_decorations',
  $$ values ('lamp', 'lobby', 3) $$, 'And decorations'
);
select results_eq(
  'select user_id from public.shared_inn_members', array[pg_temp.id('ben')], 'But alone'
);
select public.leave_partner();
select is(
  (select count(*) from public.shared_inns), 1::bigint, 'Without a partner, leaving does nothing'
);
select pg_temp.sign_in('ann');
select results_eq(
  'select id from public.shared_inn_decorations', array[pg_temp.id('lamp')],
  'The partner keeps the inn as it was'
);
select results_eq(
  'select user_id from public.shared_inn_members', array[pg_temp.id('ann')], 'Also alone'
);
select results_eq(
  'select coins from public.shared_inns', array[8], 'With the other half of the coins'
);

-- Coming back
select public.invite_partner(pg_temp.id('ben'));
select pg_temp.sign_in('ben');
select is(public.join_shared_inn(pg_temp.id('ann')), 'joined', 'Ben moves in again');
select results_eq(
  'select coins, (select count(*) from public.shared_inn_decorations) from public.shared_inns',
  $$ values (15, 1::bigint) $$, 'That doubles neither coins nor decorations'
);
select set_eq(
  'select area::text, level, damage from public.shared_inn_areas', 'select * from before',
  'And the rooms are as they were'
);
select public.leave_partner();
select pg_temp.sign_in('ann');

-- Someone who has a partner already
select public.invite_partner(pg_temp.id('cat'));
select pg_temp.sign_in('cat');
select is(public.join_shared_inn(pg_temp.id('ann')), 'joined', 'Cat moves in with Ann');
select pg_temp.sign_in('ben');
select public.invite_partner(pg_temp.id('ann'));
select pg_temp.sign_in('ann');
select is(
  public.join_shared_inn(pg_temp.id('ben')), 'has_partner', 'Nobody loses a partner by accident'
);
select isnt_empty('select * from public.shared_inn_invitations', 'The invitation waits');

-- The end of a friendship
select isnt_empty(
  'delete from public.friendships
   where pg_temp.id(''cat'') in (user_a, user_b) returning 1', 'Ann ends the friendship with Cat'
);
select results_eq(
  'select user_id from public.shared_inn_members', array[pg_temp.id('ann')],
  'Ann has a copy of the inn, alone'
);
select pg_temp.sign_in('cat');
select results_eq(
  'select user_id from public.shared_inn_members', array[pg_temp.id('cat')],
  'Cat keeps the inn, alone'
);
select isnt_empty('select * from public.shared_inn_decorations', 'With what is in it');

-- Blocks
select pg_temp.sign_in('ann');
select is(public.join_shared_inn(pg_temp.id('ben')), 'joined', 'Ann moves in with Ben');
select public.block_person(pg_temp.id('ben'), 'harassment');
select results_eq(
  'select user_id from public.shared_inn_members', array[pg_temp.id('ann')],
  'A block ends the partnership, and the one who blocks keeps a copy'
);
select results_eq(
  'select shared_names from public.friend_blocks', $$ values (array['Ours']) $$,
  'It remembers the name of the inn'
);
select is(
  public.invite_partner(pg_temp.id('ben')), 'not_friends', 'They cannot be partners again'
);
select pg_temp.sign_in('ben');
select results_eq(
  'select user_id from public.shared_inn_members', array[pg_temp.id('ben')],
  'The other one keeps the inn as well'
);
select public.invite_partner(pg_temp.id('cat'));
select public.block_person(pg_temp.id('cat'));
select is_empty(
  'select * from public.shared_inn_invitations', 'A block takes back the invitation'
);

-- Replaced phones
select pg_temp.sign_out();
delete from auth.sessions where id = pg_temp.id('ben');
select pg_temp.sign_in('ben');
select is_empty(
  $$ select id from public.shared_inns union all
     select user_id from public.shared_inn_members union all
     select inn_id from public.shared_inn_areas union all
     select id from public.shared_inn_decorations $$,
  'A phone that was replaced sees nothing'
);
select is(
  array(select distinct pg_temp.error_of(call) from unnest(array[
    $$ select public.open_shared_inn('Late') $$,
    $$ select public.invite_partner(pg_temp.id('ann')) $$,
    $$ select public.join_shared_inn(pg_temp.id('ann')) $$,
    $$ select public.leave_partner() $$,
    $$ select public.save_shared_area(0, 0, 'lobby', 1, 0) $$,
    $$ select public.save_shared_decoration(0, 0, pg_temp.id('x'), 'lamp') $$,
    $$ select public.give_shared_coins(pg_temp.id('late'), 1) $$,
    $$ select public.add_shared_night(pg_temp.today(), 1, 0, 0) $$
  ]) as call),
  array['42501 Not signed in'], 'And can do nothing'
);

-- Deleting an account
select pg_temp.sign_out();
select pg_temp.sign_up('fay', 'gus');
select pg_temp.befriend('fay', 'gus');
select pg_temp.sign_in('fay');
select public.open_shared_inn('Fays');
select public.invite_partner(pg_temp.id('gus'));
select pg_temp.sign_in('gus');
select public.join_shared_inn(pg_temp.id('fay'));
select pg_temp.sign_in('fay');
select lives_ok('select public.delete_account()', 'A partner can delete their account');
select pg_temp.sign_out();
select results_eq(
  $$ select user_id from public.shared_inn_members
     join public.shared_inns on id = inn_id where name = 'Fays' $$,
  array[pg_temp.id('gus')], 'The other one keeps the inn, and there is no copy'
);

-- A full storage, which two inns that were joined can go beyond
insert into public.shared_inn_decorations (id, inn_id, decoration_id, area, x, y)
select md5('piece' || i)::uuid, id, 'lamp', case when i = 1 then 'lobby' end,
  case when i = 1 then 1 end, case when i = 1 then 1 end
from public.shared_inns, generate_series(1, 501) as i where name = 'Fays';
select pg_temp.sign_in('gus');
select throws_ok(
  format('select public.save_shared_decoration(%s, 0, pg_temp.id(''new''), ''lamp'')',
    (select version from public.shared_inns)),
  '23514', 'Too many decorations', 'There is an end to what an inn can hold'
);
select is(
  public.save_shared_decoration(
    (select version from public.shared_inns), 0, md5('piece1')::uuid, 'lamp'
  ), 'saved', 'But pieces that are there can still be moved'
);
select pg_temp.sign_out();

select * from finish();
rollback;
