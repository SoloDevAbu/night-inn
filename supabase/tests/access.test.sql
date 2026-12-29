-- Rules for the whole schema. They also cover tables and functions that later
-- migrations add.
begin;
\ir helpers.psql
select * from no_plan();

select is_empty(
  $$ select oid::regclass from pg_class
     where relnamespace in ('public'::regnamespace, 'private'::regnamespace)
       and relkind in ('r', 'p') and not relrowsecurity $$,
  'Every table has row level security'
);

select is_empty(
  $$ select oid::regclass from pg_class
     where relnamespace = 'public'::regnamespace and relkind in ('v', 'm')
       and not coalesce(reloptions @> '{security_invoker=true}', false) $$,
  'No view goes around row level security'
);

select is_empty(
  $$ select oid::regclass, privilege from pg_class,
       unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) as privilege
     where relnamespace in ('public'::regnamespace, 'private'::regnamespace)
       and relkind in ('r', 'p', 'v', 'm')
       and (has_table_privilege('anon', oid, privilege)
         or privilege in ('select', 'insert', 'update', 'references')
           and has_any_column_privilege('anon', oid, privilege)) $$,
  'Without signing in, no table can be used'
);

select is_empty(
  $$ select oid::regclass, privilege from pg_class,
       unnest(array['truncate', 'references', 'trigger']) as privilege
     where relnamespace = 'public'::regnamespace and relkind in ('r', 'p')
       and has_table_privilege('authenticated', oid, privilege) $$,
  'Users have no rights that row level security does not check'
);

select is_empty(
  $$ select oid::regprocedure from pg_proc
     where pronamespace in ('public'::regnamespace, 'private'::regnamespace)
       and has_function_privilege('anon', oid, 'execute') $$,
  'Without signing in, no function can be called'
);

select is_empty(
  $$ select oid::regprocedure from pg_proc
     where pronamespace in ('public'::regnamespace, 'private'::regnamespace)
       and prosecdef and not coalesce(proconfig @> '{"search_path=\"\""}', false) $$,
  'Every function with extra rights has a fixed search path'
);

select set_eq(
  $$ select proname::text from pg_proc
     where pronamespace = 'public'::regnamespace
       and has_function_privilege('authenticated', oid, 'execute') $$,
  array[
    'add_friend', 'add_shared_night', 'block_person', 'challenge_group_code',
    'create_challenge_group', 'delete_account', 'friend_code', 'give_shared_coins',
    'invite_partner', 'join_challenge_group', 'join_shared_inn', 'leave_partner',
    'open_shared_inn', 'past_people', 'report_story', 'save_shared_area',
    'save_shared_decoration', 'start_challenges'
  ],
  'Users can call only the functions listed here'
);

select is_empty(
  $$ select oid::regclass from pg_class
     where relnamespace = 'private'::regnamespace and relkind in ('r', 'p')
       and has_table_privilege('authenticated', oid, 'select') $$,
  'Private tables are out of reach'
);

-- What a migration creates is closed until it says otherwise.
create table public.new_table (id integer);
create function public.new_function() returns integer language sql as 'select 1';
select ok(
  not has_table_privilege('authenticated', 'public.new_table', 'select'),
  'A new table is closed'
);
select ok(
  not has_function_privilege('authenticated', 'public.new_function()', 'execute'),
  'A new function is closed'
);

select * from finish();
rollback;
