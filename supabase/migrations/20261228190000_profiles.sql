-- Nothing in `public` is reachable by the app unless a migration grants it.
-- Newer Supabase projects do this by default, older ones do not.
alter default privileges for role postgres in schema public
  revoke all on tables from anon, authenticated, service_role;
alter default privileges for role postgres in schema public
  revoke all on sequences from anon, authenticated, service_role;
alter default privileges for role postgres in schema public
  revoke all on functions from anon, authenticated, service_role;
-- Postgres lets everyone call new functions. That default is global, so it
-- cannot be revoked for one schema only.
alter default privileges for role postgres
  revoke execute on functions from public;

-- Helpers for the policies. The Data API does not expose this schema.
create schema private;
grant usage on schema private to authenticated;

-- A name that other people can see. The app allows 24 characters as a person
-- counts them. One emoji can be many code points, so this limit is wider.
create domain private.display_name as text
  check (char_length(value) <= 200 and btrim(value) <> '');

-- An id from the app's content files, such as a guest or a decoration.
create domain private.content_id as text
  check (char_length(value) between 1 and 64);

create domain private.area_id as text
  check (value in ('lobby', 'bedrooms', 'kitchen', 'garden', 'tower', 'basement'));

create function private.set_updated_at() returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- What other people may see of a user. Never put an email or sleep data here.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name private.display_name not null default 'Innkeeper',
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
grant select, update (display_name) on public.profiles to authenticated;

create policy "Users rename themselves" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Reading profiles depends on friends and groups, so that policy is in the
-- migration for group challenges.

create function private.create_profile() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end;
$$;

create trigger create_profile after insert on auth.users
  for each row execute function private.create_profile();

-- Deletes the signed-in user and, through the foreign keys, all of their data.
create function public.delete_account() returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise insufficient_privilege using message = 'Not signed in';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;

grant execute on function public.delete_account() to authenticated;
