begin;
\ir helpers.psql
select * from no_plan();

select pg_temp.sign_up('gone', 'back', 'new', 'member');
update auth.users set created_at = now() - interval '2 years', last_sign_in_at = null
where id <> pg_temp.id('new');
update auth.sessions
set created_at = now() - interval '2 years', updated_at = now() - interval '13 months';
update auth.sessions set refreshed_at = now() at time zone 'utc' - interval '11 months'
where user_id = pg_temp.id('back');
update auth.users set is_anonymous = false, email = 'member@example.com'
where id = pg_temp.id('member');
insert into public.inns (owner_id, name, areas)
select id, 'Night Inn', '[{"id": "lobby", "level": 1, "damage": 0}]' from public.profiles;

select is(private.delete_idle_guests(), 1, 'One guest has been away for more than a year');
select set_eq(
  'select owner_id from public.inns',
  array[pg_temp.id('back'), pg_temp.id('new'), pg_temp.id('member')],
  'Their inn is gone. Whoever used the app, is new or has an email stays'
);
select is(private.delete_idle_guests(), 0, 'And nobody else');

insert into auth.audit_log_entries (id, created_at) values
  (pg_temp.id('old'), now() - interval '31 days'), (pg_temp.id('new'), now());
select private.delete_old_sign_ins();
select results_eq(
  'select id from auth.audit_log_entries', array[pg_temp.id('new')],
  'The log of sign-ins goes back 30 days'
);

select set_eq(
  'select command from cron.job',
  array['select private.delete_idle_guests()', 'select private.delete_old_sign_ins()'],
  'Both run by themselves'
);
select pg_temp.sign_in('new');
select throws_ok(
  'select private.delete_idle_guests()', '42501',
  'permission denied for function delete_idle_guests', 'Users cannot start it'
);

select pg_temp.sign_out();
select * from finish();
rollback;
