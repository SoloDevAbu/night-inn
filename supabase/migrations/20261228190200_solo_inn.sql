-- The phone owns the solo inn. These tables hold copies that it sends, and the
-- last copy wins.

-- What friends see when they visit.
create table public.inns (
  owner_id uuid primary key references public.profiles (id) on delete cascade,
  name private.display_name not null,
  areas jsonb not null
    check (jsonb_typeof(areas) = 'array' and octet_length(areas::text) <= 4096),
  decorations jsonb not null default '[]'
    check (jsonb_typeof(decorations) = 'array' and octet_length(decorations::text) <= 131072),
  -- Ids of the guests who are staying.
  guests jsonb not null default '[]'
    check (jsonb_typeof(guests) = 'array' and octet_length(guests::text) <= 16384),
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
  -- A fixed list, so that recordings, transcripts, the night log and the names
  -- of blocked apps have no place here.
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
