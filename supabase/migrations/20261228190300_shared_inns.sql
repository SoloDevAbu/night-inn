-- An inn that two partners run together. The server owns it: the app can only
-- read it and leave. Everything else goes through functions, so that two phones
-- cannot overwrite each other's changes.
create table public.shared_inns (
  id uuid primary key default gen_random_uuid(),
  name private.display_name not null,
  coins integer not null default 0 check (coins >= 0),
  created_at timestamptz not null default now()
);

create table public.shared_inn_members (
  -- The key, because a user can be in one shared inn only.
  user_id uuid primary key references public.profiles (id) on delete cascade,
  inn_id uuid not null references public.shared_inns (id) on delete cascade,
  -- Two seats cap the inn at two people, even if several join at once.
  seat smallint not null check (seat between 1 and 2),
  joined_at timestamptz not null default now(),
  unique (inn_id, seat)
);

-- The open areas. One that is missing is still locked.
create table public.shared_inn_areas (
  inn_id uuid not null references public.shared_inns (id) on delete cascade,
  area private.area_id not null,
  level smallint not null default 1 check (level between 1 and 5),
  damage smallint not null default 0 check (damage between 0 and 100),
  primary key (inn_id, area)
);

create table public.shared_inn_decorations (
  id uuid primary key default gen_random_uuid(),
  inn_id uuid not null references public.shared_inns (id) on delete cascade,
  decoration_id private.content_id not null,
  -- These three are null while it is in storage.
  area private.area_id,
  x smallint,
  y smallint,
  check (num_nulls(area, x, y) in (0, 3))
);

create index on public.shared_inn_decorations (inn_id);

create function private.shared_inn_id() returns uuid
language sql stable security definer set search_path = ''
as $$
  select inn_id from public.shared_inn_members where user_id = (select auth.uid());
$$;

grant execute on function private.shared_inn_id() to authenticated;

alter table public.shared_inns enable row level security;
alter table public.shared_inn_members enable row level security;
alter table public.shared_inn_areas enable row level security;
alter table public.shared_inn_decorations enable row level security;

grant select on
  public.shared_inns,
  public.shared_inn_members,
  public.shared_inn_areas,
  public.shared_inn_decorations
  to authenticated;
grant delete on public.shared_inn_members to authenticated;

create policy "Partners see their inn" on public.shared_inns
  for select to authenticated
  using (id = (select private.shared_inn_id()));

create policy "Partners see each other" on public.shared_inn_members
  for select to authenticated
  using (inn_id = (select private.shared_inn_id()));

create policy "Partners leave on their own" on public.shared_inn_members
  for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "Partners see the areas" on public.shared_inn_areas
  for select to authenticated
  using (inn_id = (select private.shared_inn_id()));

create policy "Partners see the decorations" on public.shared_inn_decorations
  for select to authenticated
  using (inn_id = (select private.shared_inn_id()));

-- The inn stays for the partner who is left. Without anyone, nobody could ever
-- reach it again.
create function private.delete_empty_shared_inn() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- If both leave at the same moment, the second one waits here and then sees
  -- that the first is gone.
  perform from public.shared_inns where id = old.inn_id for update;
  delete from public.shared_inns
  where id = old.inn_id
    and not exists (
      select from public.shared_inn_members where inn_id = old.inn_id
    );
  return null;
end;
$$;

create trigger delete_empty_shared_inn after delete on public.shared_inn_members
  for each row execute function private.delete_empty_shared_inn();
