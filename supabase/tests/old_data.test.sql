begin;
\ir helpers.psql
select * from no_plan();

--------------------------------------------------------------------------------
-- Guests

select pg_temp.sign_up('gone', 'back', 'new', 'member', 'partner');
update auth.users set created_at = now() - interval '2 years', last_sign_in_at = null
where id <> pg_temp.id('new');
update auth.sessions
set created_at = now() - interval '2 years', updated_at = now() - interval '13 months';
update auth.sessions set refreshed_at = now() at time zone 'utc' - interval '11 months'
where user_id = pg_temp.id('back');
update auth.users
set is_anonymous = false, email = 'member@example.com', email_confirmed_at = created_at,
  last_sign_in_at = created_at
where id = pg_temp.id('member');
insert into public.inns (owner_id, name, areas)
select id, 'Night Inn', '[{"id": "lobby", "level": 1, "damage": 0}]' from public.profiles;
select pg_temp.sign_in('partner');
select public.open_shared_inn('The Yawn');
select pg_temp.sign_out();
update public.shared_inns set coins = 5000;

select is(private.delete_idle_guests(), 1, 'One guest has been away for more than a year');
select set_eq(
  'select owner_id from public.inns',
  array[
    pg_temp.id('back'), pg_temp.id('new'), pg_temp.id('member'), pg_temp.id('partner')
  ],
  'Whoever used the app, is new, has an email or a shared inn stays'
);
select results_eq(
  'select coins from public.shared_inns', array[5000], 'The shared inn keeps its coins'
);
select is(private.delete_idle_guests(), 0, 'And nobody else');

--------------------------------------------------------------------------------
-- Emails that nobody confirmed

insert into auth.users (id, email, created_at, confirmation_sent_at) values
  (pg_temp.id('typo'), 'typo@example.com', now() - interval '25 hours', now() - interval '25 hours'),
  (pg_temp.id('again'), 'again@example.com', now() - interval '9 days', now() - interval '1 hour'),
  (pg_temp.id('waiting'), 'waiting@example.com', now(), now());
update auth.users set
  email_change = id || '@example.com', email_change_token_new = id::text,
  email_change_sent_at = now() - case id
    when pg_temp.id('back') then interval '25 hours' else interval '1 hour'
  end
where id in (pg_temp.id('back'), pg_temp.id('new'));
insert into auth.one_time_tokens
  (id, user_id, token_type, token_hash, relates_to, created_at)
select id, id, 'email_change_token_new', 'hash', email_change,
  email_change_sent_at at time zone 'utc'
from auth.users where email_change <> '';

select private.delete_unconfirmed_emails();
select set_eq(
  'select email::text from auth.users where email is not null',
  array['member@example.com', 'again@example.com', 'waiting@example.com'],
  'An email goes a day after the last code. A confirmed one stays'
);
select results_eq(
  $$ select id from auth.users where email_change <> '' or email_change_token_new <> '' $$,
  array[pg_temp.id('new')], 'Also the one that a guest typed'
);
select results_eq(
  'select user_id from auth.one_time_tokens', array[pg_temp.id('new')], 'And its code'
);
select isnt_empty(
  $$ select from auth.users where id = pg_temp.id('back') $$, 'The guest stays'
);

--------------------------------------------------------------------------------
-- Rows

insert into auth.audit_log_entries (id, created_at) values
  (pg_temp.id('old'), now() - interval '31 days'), (pg_temp.id('new'), now());
create temp table today as select (now() at time zone 'utc')::date as day;
insert into private.past_people (user_id, person_id, person_name, parted_on)
select pg_temp.id('new'), pg_temp.id('back'), 'Kept', day - 30 from today
union all
select pg_temp.id('back'), pg_temp.id('new'), 'Gone', day - 31 from today;
insert into private.story_reports (story, reported_on)
select 'Kept', day - 365 from today union all select 'Gone', day - 366 from today;
insert into private.function_uses (user_id, function_name, day, uses)
select pg_temp.id('new'), 'kept', day, 1 from today
union all select pg_temp.id('new'), 'report_story', day - 1, 1 from today;
-- Nobody of these has a shared inn any more.
insert into private.shared_inn_nights (user_id, night)
select pg_temp.id('new'), day - 30 from today
union all select pg_temp.id('new'), day - 31 from today;
insert into private.shared_inn_payments (id, user_id, paid_on)
select pg_temp.id('kept'), pg_temp.id('new'), day - 60 from today
union all select pg_temp.id('gone'), pg_temp.id('new'), day - 61 from today;
select pg_temp.befriend('new', name) from unnest(array['back', 'member']) as name;
insert into public.gifts (id, sender_id, recipient_id, kind, content_id, sent_at, opened_at)
select pg_temp.id(name), pg_temp.id('new'), pg_temp.id(recipient), 'present', 'lamp',
  now() - days * interval '1 day', case when name <> 'unopened' then now() end
from (values
  ('unopened', 'back', 40), ('opened', 'member', 40), ('fresh', 'member', 30)
) as gift (name, recipient, days);
insert into public.challenge_groups (id, name) values (pg_temp.id('group'), 'Owls');
insert into public.challenge_group_members (group_id, user_id, seat)
values (pg_temp.id('group'), pg_temp.id('new'), 1);
insert into public.challenges (group_id, week, kind, target)
select pg_temp.id('group'), date_trunc('week', day)::date - ago, 'good_nights', 8
from today, unnest(array[0, 7, 42]) as ago;
insert into public.challenge_progress (group_id, week, user_id, nights)
select group_id, week, pg_temp.id('new'), 3 from public.challenges;

select private.delete_old_rows();
select results_eq(
  'select id from auth.audit_log_entries', array[pg_temp.id('new')],
  'The log of sign-ins goes back 30 days'
);
select results_eq(
  'select person_name::text from private.past_people', array['Kept'],
  'People are remembered for 30 days'
);
select results_eq(
  'select story from private.story_reports', array['Kept'], 'Reported stories for a year'
);
select results_eq(
  'select function_name from private.function_uses', array['kept'],
  'What someone did today is counted until tomorrow'
);
select results_eq(
  'select night from private.shared_inn_nights', 'select day - 30 from today',
  'Nights of a shared inn go after 30 days, also for someone who left it'
);
select results_eq(
  'select id from private.shared_inn_payments', array[pg_temp.id('kept')],
  'And payments after 60'
);
select set_eq(
  'select id from public.gifts', array[pg_temp.id('unopened'), pg_temp.id('fresh')],
  'A gift goes 30 days after it was sent, if somebody opened it'
);
select results_eq(
  'select distinct week from public.challenge_progress order by week',
  $$ select date_trunc('week', day)::date - ago from today, unnest(array[7, 0]) as ago $$,
  'Of the challenges, this week and the last one stay'
);

--------------------------------------------------------------------------------

select set_eq(
  'select command from cron.job',
  array[
    'select private.delete_idle_guests()', 'select private.delete_unconfirmed_emails()',
    'select private.delete_old_rows()'
  ],
  'All of it runs by itself'
);
select pg_temp.sign_in('new');
select throws_ok(
  format('select private.%s()', name), '42501',
  'permission denied for function ' || name, 'Users cannot start ' || name
) from unnest(array[
  'delete_idle_guests', 'delete_unconfirmed_emails', 'delete_old_rows'
]) as name;

select pg_temp.sign_out();
select * from finish();
rollback;
