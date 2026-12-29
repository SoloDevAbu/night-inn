begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'cat', 'dan', 'eve');

create temporary table codes (name text primary key, code text);
grant select, insert, update on codes to authenticated;
create function pg_temp.keep_code(owner text) returns void
language plpgsql as $$
begin
  perform pg_temp.sign_in(owner);
  insert into codes (name, code) select owner, known.code from public.friend_code() as known
  on conflict (name) do update set code = excluded.code;
end;
$$;
create function pg_temp.code_of(owner text) returns text
language sql as $$ select code from codes where name = owner $$;
grant execute on function pg_temp.keep_code, pg_temp.code_of to public;

-- Codes
select pg_temp.keep_code('ann');
select matches(
  pg_temp.code_of('ann'), '^[0-9A-HJKMNP-TV-Z]{8}$', 'A code is easy to read out'
);
select results_eq(
  'select code, expires_at from public.friend_code()',
  $$ select pg_temp.code_of('ann'), now() + interval '7 days' $$,
  'It stays the same for a week'
);
select isnt(
  (select code from public.friend_code(renew => true)), pg_temp.code_of('ann'),
  'Users can get a new one'
);
select throws_ok(
  'select * from private.friend_codes', '42501',
  'permission denied for table friend_codes',
  'Nobody can read the codes of others'
);

select pg_temp.sign_in('ben');
select is(
  public.add_friend(pg_temp.code_of('ann')), 'unknown_code',
  'The old code is worthless then'
);

select pg_temp.keep_code('ann');
select pg_temp.sign_out();
update private.friend_codes set expires_at = now() where user_id = pg_temp.id('ann');
select pg_temp.sign_in('ben');
select is(
  public.add_friend(pg_temp.code_of('ann')), 'unknown_code', 'A code runs out'
);
select pg_temp.sign_out();
update private.friend_codes set expires_at = now() + interval '23 hours'
  where user_id = pg_temp.id('ann');
select pg_temp.sign_in('ann');
select isnt(
  (select code from public.friend_code()), pg_temp.code_of('ann'),
  'A code with less than a day left is replaced'
);

-- Adding a friend
select pg_temp.keep_code('ann');
select is(public.add_friend(pg_temp.code_of('ann')), 'own_code', 'Nobody befriends themselves');
select pg_temp.sign_in('ben');
select is(public.add_friend('NOTACODE'), 'unknown_code', 'A wrong code does nothing');
select is(public.add_friend(''), 'unknown_code', 'Neither does an empty one');
select is(public.add_friend(null), 'unknown_code', 'Nor none at all');
select is_empty('select * from public.friendships', 'No friendship came of all that');
select is(
  public.add_friend(' ' || lower(left(pg_temp.code_of('ann'), 4)) || '-' || right(pg_temp.code_of('ann'), 4)),
  'added', 'The code makes a friend, however it is typed'
);
select is(public.add_friend(pg_temp.code_of('ann')), 'already_friends', 'Once is enough');

select pg_temp.sign_out();
update private.friend_codes set code = '0011AAAA' where user_id = pg_temp.id('ann');
select pg_temp.sign_in('cat');
select is(public.add_friend('OoiLaaaa'), 'added', 'Letters that look like digits count as those');

select pg_temp.sign_out();
delete from private.function_uses;
select pg_temp.sign_in('eve');
select is_empty(
  $$ select try from generate_series(1, 20) as try
     where public.add_friend('NOTACODE') <> 'unknown_code' $$,
  'A user can try 20 codes a day'
);
select is(public.add_friend('0011AAAA'), 'too_many_tries', 'But no more, not even the right one');

-- Limits. Ann has two friends so far.
select pg_temp.sign_out();
select pg_temp.sign_up(variadic array(select 'crowd' || n from generate_series(1, 28) as n));
select pg_temp.befriend('ann', 'crowd' || n) from generate_series(1, 28) as n;
select pg_temp.keep_code('dan');
select is(public.add_friend('0011AAAA'), 'friend_full', 'An inn has room for 30 friends');
select pg_temp.sign_in('ann');
select is(public.add_friend(pg_temp.code_of('dan')), 'full', 'That goes for both sides');
select pg_temp.sign_out();
delete from auth.users where id in (select pg_temp.id('crowd' || n) from generate_series(1, 28) as n);

-- The list
update public.profiles set display_name = 'Ben' where id = pg_temp.id('ben');
insert into public.inns (owner_id, name, areas) values (pg_temp.id('ben'), 'The Yawn', '[]');
select pg_temp.sign_in('ann');
insert into public.gifts (id, sender_id, recipient_id, kind, content_id) values
  (pg_temp.id('p1'), pg_temp.id('ann'), pg_temp.id('ben'), 'prank', 'imp'),
  (pg_temp.id('g1'), pg_temp.id('ann'), pg_temp.id('ben'), 'guest', 'bat');
select results_eq(
  $$ select id, display_name::text, inn_name::text, sent_kinds
     from public.friend_list order by display_name $$,
  $$ values
    (pg_temp.id('ben'), 'Ben', 'The Yawn', array['guest', 'prank']),
    (pg_temp.id('cat'), 'Innkeeper', null, array[]::text[]) $$,
  'Users see their friends, and what they cannot send right now'
);
select pg_temp.sign_in('ben');
select results_eq(
  'select id, sent_kinds from public.friend_list',
  $$ values (pg_temp.id('ann'), array[]::text[]) $$,
  'What a friend sent does not count as sent'
);
select pg_temp.sign_in('eve');
select is_empty('select * from public.friend_list', 'Strangers see nobody');

-- Help with repairs
select pg_temp.sign_in('ann');
select lives_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('ben'), 'repair', 'kitchen') $$,
  'Users can help a friend with repairs'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('cat'), 'repair', 'attic') $$, '23514',
  'new row for relation "gifts" violates check constraint "gifts_repair_check"',
  'Only areas can be repaired'
);

select throws_ok(
  'select sent_at from public.gifts', '42501',
  'permission denied for table gifts',
  'Nobody sees at what time a friend was awake to send something'
);

-- One waiting gift of a kind
select pg_temp.sign_out();
update public.gifts set sent_at = now() - interval '3 days';
select pg_temp.sign_in('ann');
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('ben'), 'guest', 'owl') $$, '23505',
  'duplicate key value violates unique constraint "gifts_one_waiting"',
  'Gifts do not pile up'
);
select results_eq(
  $$ select sent_kinds from public.friend_list where id = pg_temp.id('ben') $$,
  $$ values (array['guest', 'prank', 'repair']) $$,
  'The list says so'
);
select pg_temp.sign_in('ben');
update public.gifts set opened_at = now() where id = pg_temp.id('g1');
select pg_temp.sign_in('ann');
select results_eq(
  $$ select sent_kinds from public.friend_list where id = pg_temp.id('ben') $$,
  $$ values (array['prank', 'repair']) $$,
  'Once it is opened, the next one can come'
);
select lives_ok(
  $$ insert into public.gifts (id, sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('g2'), pg_temp.id('ann'), pg_temp.id('ben'), 'guest', 'owl') $$,
  'And it can be sent'
);
select set_eq(
  'select id from public.gifts where kind <> ''repair''',
  array[pg_temp.id('g2'), pg_temp.id('p1')],
  'The opened one is forgotten, and the other kinds stay'
);

-- Ending a friendship
select pg_temp.sign_in('ben');
update public.gifts set opened_at = now() where id = pg_temp.id('g2');
delete from public.friendships;
select results_eq(
  'select id from public.gifts', array[pg_temp.id('g2')],
  'Unopened gifts go with the friendship'
);

select pg_temp.keep_code('ben');
select pg_temp.sign_in('ann');
select is(public.add_friend(pg_temp.code_of('ben')), 'added', 'Friends can make up');
delete from public.friendships where pg_temp.id('ben') in (user_a, user_b);
select pg_temp.sign_in('ben');
select is(
  (select code from public.friend_code()), pg_temp.code_of('ben'),
  'Whoever was left keeps their code'
);
select is(
  public.add_friend('0011AAAA'), 'unknown_code',
  'But cannot come back with the code of the one who ended it'
);
select pg_temp.sign_out();
insert into private.friend_codes values
  (pg_temp.id('ann'), '0011AAAA', now() + interval '7 days');
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ben'), pg_temp.id('ann'), 'prank', 'imp') $$, '42501',
  'Not friends any more',
  'A gift that was let through while the friendship ended is refused'
);

-- Blocking
select pg_temp.sign_in('cat');
insert into public.gifts (sender_id, recipient_id, kind, content_id)
  values (pg_temp.id('cat'), pg_temp.id('ann'), 'prank', 'imp');
select pg_temp.sign_in('ann');
select throws_ok(
  $$ select public.block_person(pg_temp.id('eve')) $$, '42501', 'Not someone you know',
  'Strangers cannot be blocked, which would tell their name'
);
select throws_ok(
  $$ select public.block_person(pg_temp.id('ann')) $$, '42501', 'Not someone you know',
  'Neither can oneself'
);
select throws_ok(
  $$ select public.block_person(pg_temp.id('nobody')) $$, '42501', 'Not someone you know',
  'Nor someone who does not exist'
);
select throws_ok(
  $$ select public.block_person(null) $$, '42501', 'Not someone you know',
  'Nor nobody'
);
select throws_ok(
  $$ insert into public.friend_blocks (blocker_id, blocked_id, blocked_name)
     values (pg_temp.id('eve'), pg_temp.id('ann'), 'Ann') $$, '42501',
  'permission denied for table friend_blocks',
  'Nobody can block in the name of someone else'
);
select lives_ok(
  $$ select public.block_person(pg_temp.id('cat')) $$, 'Users can block a friend'
);
select is_empty('select * from public.friendships', 'That ends the friendship');
select is_empty('select id from public.gifts where opened_at is null', 'And takes away what waits');
select results_eq(
  'select blocked_id, blocked_name::text from public.friend_blocks',
  $$ values (pg_temp.id('cat'), 'Innkeeper') $$,
  'The user sees whom they blocked'
);
select lives_ok(
  $$ select public.block_person(pg_temp.id('cat')) $$, 'Again does no harm'
);

select pg_temp.keep_code('cat');
select is_empty('select * from public.friend_blocks', 'The other one does not see the block');
select is(public.add_friend('0011AAAA'), 'unknown_code', 'And cannot come back');
select is_empty(
  'delete from public.friend_blocks returning 1', 'Nor take the block away'
);
select pg_temp.sign_in('ann');
select is(public.add_friend(pg_temp.code_of('cat')), 'blocked', 'The blocker has to unblock first');
select isnt_empty('delete from public.friend_blocks returning 1', 'Which they can');
select pg_temp.sign_in('cat');
select is(
  public.add_friend('0011AAAA'), 'unknown_code',
  'Even then, the other one cannot come back with the old code'
);
select pg_temp.sign_in('ann');
select is(public.add_friend(pg_temp.code_of('cat')), 'added', 'Then all is well again');

-- Reporting
select throws_ok(
  $$ select public.block_person(pg_temp.id('cat'), 'Cat is mean') $$, '23514',
  'new row for relation "friend_reports" violates check constraint "friend_reports_reason_check"',
  'A report is one of a few reasons, not a text'
);
select isnt_empty('select * from public.friendships', 'A refused report changes nothing');
select pg_temp.sign_out();
update public.profiles set display_name = 'Rude' where id = pg_temp.id('cat');
insert into public.inns (owner_id, name, areas) values (pg_temp.id('cat'), 'Ruder', '[]');
select pg_temp.sign_in('ann');
select public.block_person(pg_temp.id('cat'));
select pg_temp.keep_code('cat');
update public.profiles set display_name = 'Nice' where id = pg_temp.id('cat');
update public.inns set name = 'Nicer';
select throws_ok(
  'select * from private.friend_reports', '42501',
  'permission denied for table friend_reports',
  'Nobody can read reports'
);
select pg_temp.sign_in('ann');
select public.block_person(pg_temp.id('cat'), 'harassment');
select public.block_person(pg_temp.id('cat'), 'name');
select pg_temp.sign_out();
prepare reports as
  select reporter_id, reported_id, reason, reported_name::text, reported_inn_name::text
  from private.friend_reports order by reported_name;
select results_eq(
  'reports',
  $$ values (pg_temp.id('ann'), pg_temp.id('cat'), 'name', 'Rude', 'Ruder') $$,
  'A report has the names from when the user blocked them, and each block one report'
);
-- All of this test happens at one moment, but blocks do not.
update public.friend_blocks set created_at = now() - interval '1 day';
update private.friend_reports set blocked_at = now() - interval '1 day';
select pg_temp.sign_in('ann');
delete from public.friend_blocks;
select is(public.add_friend(pg_temp.code_of('cat')), 'added', 'They make up');
select pg_temp.sign_in('cat');
update public.profiles set display_name = 'Worse' where id = pg_temp.id('cat');
select pg_temp.sign_in('ann');
select public.block_person(pg_temp.id('cat'), 'name');
select pg_temp.sign_out();
select results_eq(
  'reports',
  $$ values
    (pg_temp.id('ann'), pg_temp.id('cat'), 'name', 'Rude', 'Ruder'),
    (pg_temp.id('ann'), pg_temp.id('cat'), 'name', 'Worse', 'Nicer') $$,
  'A later block has a report of its own, with the new names'
);
delete from auth.users where id = pg_temp.id('ann');
select results_eq(
  'select distinct reporter_id, reported_id from private.friend_reports',
  $$ values (null::uuid, pg_temp.id('cat')) $$,
  'Reports outlive the account of whoever sent them'
);
delete from auth.users where id = pg_temp.id('cat');
select is_empty('select * from private.friend_reports', 'But not the one it is about');

-- A phone that was replaced
select pg_temp.befriend('ben', 'dan');
insert into public.gifts (id, sender_id, recipient_id, kind, content_id)
  values (pg_temp.id('late'), pg_temp.id('dan'), pg_temp.id('ben'), 'guest', 'bat');
delete from auth.sessions where id = pg_temp.id('ben');
select pg_temp.sign_in('ben');
select is_empty(
  $$ select statement from unnest(array[
       'select public.friend_code()',
       'select public.add_friend(''0011AAAA'')',
       'select public.block_person(pg_temp.id(''dan''))'
     ]) as statement
     where pg_temp.error_of(statement) is distinct from '42501 Not signed in' $$,
  'Without a session, no function works'
);
select is_empty(
  $$ select 1 from public.friendships union all select 1 from public.gifts
     union all select 1 from public.friend_blocks $$,
  'And nothing can be seen'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ben'), pg_temp.id('dan'), 'guest', 'bat') $$, '42501',
  'new row violates row-level security policy "Only while signed in" for table "gifts"',
  'Or sent'
);
select is_empty(
  'update public.gifts set opened_at = now() returning 1', 'Or opened'
);

-- Leaving takes everything along.
select pg_temp.sign_out();
insert into auth.sessions (id, user_id) values (pg_temp.id('ben'), pg_temp.id('ben'));
select pg_temp.sign_in('ben');
select lives_ok('select public.delete_account()', 'A user with friends and gifts can leave');
select pg_temp.sign_out();
select is_empty(
  $$ select 1 from public.friendships union all select 1 from public.gifts $$,
  'Nothing is left of them'
);

select * from finish();
rollback;
