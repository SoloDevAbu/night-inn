begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('ann', 'ben', 'cat', 'eve');
select pg_temp.befriend('ann', 'ben');
select pg_temp.befriend('ann', 'cat');

select throws_ok(
  $$ insert into public.friendships (user_a, user_b)
     select user_b, user_a from public.friendships $$, '23514',
  'new row for relation "friendships" violates check constraint "friendships_check"',
  'The same pair cannot be stored the other way round'
);

select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('ann'), 'present', 'lamp') $$, '23514',
  'new row for relation "gifts" violates check constraint "gifts_check"',
  'Nobody can be their own friend and send themselves gifts'
);

-- Friendships
select pg_temp.sign_in('ben');
select results_eq(
  'select count(*) from public.friendships', array[1::bigint],
  'Users see only their own friendships'
);
select throws_ok(
  $$ select pg_temp.befriend('ben', 'eve') $$, '42501',
  'permission denied for table friendships',
  'Nobody can make themselves a friend of someone else'
);
select throws_ok(
  $$ update public.friendships set user_a = pg_temp.id('eve') $$, '42501',
  'permission denied for table friendships',
  'A friendship cannot be changed'
);
select pg_temp.sign_in('eve');
select is_empty('select * from public.friendships', 'Strangers see no friendships');
select is_empty(
  'delete from public.friendships returning 1',
  'Strangers cannot end a friendship'
);

-- Sending
select pg_temp.sign_in('ann');
select lives_ok(
  $$ insert into public.gifts (id, sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('gift'), pg_temp.id('ann'), pg_temp.id('ben'), 'present', 'candle') $$,
  'Users can send a gift to a friend'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('ben'), 'present', 'lamp') $$, '23505',
  'duplicate key value violates unique constraint "gifts_sender_id_recipient_id_kind_sent_on_key"',
  'A friend gets one gift of a kind per day'
);
select lives_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('ben'), 'prank', 'imp') $$,
  'A prank on the same day is fine'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('eve'), 'prank', 'imp') $$, '42501',
  'new row violates row-level security policy for table "gifts"',
  'Strangers cannot be sent anything'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('cat'), pg_temp.id('ann'), 'present', 'lamp') $$, '42501',
  'new row violates row-level security policy for table "gifts"',
  'Gifts cannot be sent in the name of someone else'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id, sent_at)
     values (pg_temp.id('ann'), pg_temp.id('cat'), 'present', 'lamp', '2020-01-01') $$, '42501',
  'permission denied for table gifts',
  'The sender cannot choose the time, which would go around the daily limit'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ann'), pg_temp.id('cat'), 'curse', 'imp') $$, '23514',
  'new row for relation "gifts" violates check constraint "gifts_kind_check"',
  'Only known kinds can be sent'
);
select is_empty(
  $$ select text from unnest(array[
       'call me on +91 99999 99999', 'Loser', 'a b', '', '-a', repeat('a', 65), e'a\n'
     ]) as text
     where pg_temp.error_of(format(
       'insert into public.gifts (sender_id, recipient_id, kind, content_id)
        values (pg_temp.id(''ann''), pg_temp.id(''cat''), ''present'', %L)', text))
       is distinct from '23514 value for domain private.content_id violates check constraint "content_id_check"' $$,
  'A gift cannot carry a message'
);
select is_empty(
  'update public.gifts set opened_at = now() returning 1',
  'The sender cannot open a gift'
);
select throws_ok(
  'delete from public.gifts', '42501',
  'permission denied for table gifts',
  'A gift cannot be taken back'
);

-- Receiving
select pg_temp.sign_in('cat');
select is_empty('select id from public.gifts', 'Other friends do not see the gift');
select is_empty(
  'update public.gifts set opened_at = now() returning 1',
  'Other friends cannot open it'
);
select pg_temp.sign_in('ben');
select throws_ok(
  $$ update public.gifts set content_id = 'crown' $$, '42501',
  'permission denied for table gifts',
  'The recipient cannot turn it into something better'
);
select results_eq(
  $$ update public.gifts set opened_at = '2020-01-01' where id = pg_temp.id('gift')
     returning opened_at $$,
  $$ select date_trunc('day', now(), 'UTC') $$,
  'The recipient opens it, and the sender only learns the day, by the server''s clock'
);
select is_empty(
  $$ update public.gifts set opened_at = now() where id = pg_temp.id('gift') returning 1 $$,
  'It cannot be opened twice'
);
select is_empty(
  $$ update public.gifts set opened_at = null where id = pg_temp.id('gift') returning 1 $$,
  'It cannot be closed again'
);

-- Ending a friendship
select isnt_empty(
  'delete from public.friendships returning 1',
  'Either friend can end the friendship'
);
select throws_ok(
  $$ insert into public.gifts (sender_id, recipient_id, kind, content_id)
     values (pg_temp.id('ben'), pg_temp.id('ann'), 'present', 'candle') $$, '42501',
  'new row violates row-level security policy for table "gifts"',
  'Former friends cannot send gifts'
);

select * from finish();
rollback;
