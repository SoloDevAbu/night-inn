-- The phone owns the solo inn. These tables hold copies that it sends, and the
-- last copy wins.

-- Friends can read an inn, so its lists hold nothing but what these functions
-- describe. They are also the format that the app writes and reads.

-- [{"id": "lobby", "level": 1, "damage": 0}]
create function private.is_area_list(list jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select case when jsonb_typeof(list) = 'array' then not exists (
    select from jsonb_array_elements(list) as item
    where not coalesce(
      case when jsonb_typeof(item) = 'object' then
        item - array['id', 'level', 'damage'] = '{}'
        and private.is_area_id(item ->> 'id')
        and jsonb_typeof(item -> 'level') = 'number'
        and item ->> 'level' ~ '^[1-5]$'
        and jsonb_typeof(item -> 'damage') = 'number'
        and item ->> 'damage' ~ '^([0-9]|[1-9][0-9]|100)$'
      end, false)
  ) else false end;
$$;

-- [{"decoration_id": "lamp", "area": "lobby", "x": 3, "y": 0}], placed ones only
create function private.is_decoration_list(list jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select case when jsonb_typeof(list) = 'array' then not exists (
    select from jsonb_array_elements(list) as item
    where not coalesce(
      case when jsonb_typeof(item) = 'object' then
        item - array['decoration_id', 'area', 'x', 'y'] = '{}'
        and private.is_content_id(item ->> 'decoration_id')
        and private.is_area_id(item ->> 'area')
        and jsonb_typeof(item -> 'x') = 'number'
        and item ->> 'x' ~ '^[0-9]{1,3}$'
        and jsonb_typeof(item -> 'y') = 'number'
        and item ->> 'y' ~ '^[0-9]{1,3}$'
      end, false)
  ) else false end;
$$;

-- ["sleepy_ghost"]
create function private.is_guest_list(list jsonb) returns boolean
language sql immutable set search_path = ''
as $$
  select case when jsonb_typeof(list) = 'array' then not exists (
    select from jsonb_array_elements(list) as item
    where not coalesce(
      jsonb_typeof(item) = 'string' and private.is_content_id(item #>> '{}'),
      false)
  ) else false end;
$$;

grant execute on function
  private.is_area_list(jsonb),
  private.is_decoration_list(jsonb),
  private.is_guest_list(jsonb)
  to authenticated;

-- What friends see when they visit.
create table public.inns (
  owner_id uuid primary key references public.profiles (id) on delete cascade,
  name private.display_name not null,
  areas jsonb not null
    check (octet_length(areas::text) <= 4096 and private.is_area_list(areas)),
  decorations jsonb not null default '[]'
    check (octet_length(decorations::text) <= 131072 and private.is_decoration_list(decorations)),
  -- Ids of the guests who are staying.
  guests jsonb not null default '[]'
    check (octet_length(guests::text) <= 16384 and private.is_guest_list(guests)),
  updated_at timestamptz not null default now()
);

create trigger set_updated_at before insert or update on public.inns
  for each row execute function private.set_updated_at();

alter table public.inns enable row level security;
grant select, insert, update, delete on public.inns to authenticated;

create policy "Owners and friends see an inn" on public.inns
  for select to authenticated
  using (
    owner_id = (select auth.uid())
    or owner_id in (select private.friend_ids())
  );

create policy "Owners add their inn" on public.inns
  for insert to authenticated
  with check (owner_id = (select auth.uid()));

create policy "Owners change their inn" on public.inns
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "Owners remove their inn" on public.inns
  for delete to authenticated
  using (owner_id = (select auth.uid()));

-- A private backup of the game, one row per topic, for moving to a new phone.
create table public.saves (
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- There is no topic for recordings, transcripts, the night log or the names
  -- of blocked apps. The payload itself is not checked, so keeping them out of
  -- it is up to the app.
  topic text not null
    check (topic in ('inn', 'decorations', 'guest_book', 'wallet', 'streak', 'quests')),
  payload jsonb not null
    check (jsonb_typeof(payload) = 'object' and octet_length(payload::text) <= 262144),
  updated_at timestamptz not null default now(),
  primary key (user_id, topic)
);

create trigger set_updated_at before insert or update on public.saves
  for each row execute function private.set_updated_at();

alter table public.saves enable row level security;
grant select, insert, update, delete on public.saves to authenticated;

create policy "Users manage their own saves" on public.saves
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
