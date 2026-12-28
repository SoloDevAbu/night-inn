-- Groups of friends with a new challenge every week. The app reads them, sends
-- its own progress and can leave. Functions do the rest.
create table public.challenge_groups (
  id uuid primary key default gen_random_uuid(),
  name private.display_name not null,
  created_at timestamptz not null default now()
);

create table public.challenge_group_members (
  group_id uuid not null references public.challenge_groups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- Caps the size of a group, even if several people join at once.
  seat smallint not null check (seat between 1 and 8),
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id),
  unique (group_id, seat)
);

create index on public.challenge_group_members (user_id);

create table public.challenges (
  group_id uuid not null references public.challenge_groups (id) on delete cascade,
  -- A Monday.
  week date not null check (extract(isodow from week) = 1),
  -- All of them count nights, so members never see each other's sleep times.
  kind text not null check (kind in ('good_nights', 'on_time_nights', 'calm_nights')),
  -- In nights, for the whole group together.
  target smallint not null check (target between 1 and 56),
  primary key (group_id, week)
);

create table public.challenge_progress (
  group_id uuid not null,
  week date not null,
  user_id uuid not null,
  nights smallint not null check (nights between 0 and 7),
  primary key (group_id, week, user_id),
  foreign key (group_id, week)
    references public.challenges (group_id, week) on delete cascade,
  -- Only members can take part, and leaving takes their progress with them.
  foreign key (group_id, user_id)
    references public.challenge_group_members (group_id, user_id) on delete cascade
);

create index on public.challenge_progress (group_id, user_id);

create function private.challenge_group_ids() returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select group_id from public.challenge_group_members where user_id = (select auth.uid());
$$;

grant execute on function private.challenge_group_ids() to authenticated;

alter table public.challenge_groups enable row level security;
alter table public.challenge_group_members enable row level security;
alter table public.challenges enable row level security;
alter table public.challenge_progress enable row level security;

grant select on
  public.challenge_groups,
  public.challenge_group_members,
  public.challenges,
  public.challenge_progress
  to authenticated;
grant delete on public.challenge_group_members to authenticated;
grant insert, update on public.challenge_progress to authenticated;

create policy "Members see their groups" on public.challenge_groups
  for select to authenticated
  using (id in (select private.challenge_group_ids()));

create policy "Members see each other" on public.challenge_group_members
  for select to authenticated
  using (group_id in (select private.challenge_group_ids()));

create policy "Members leave on their own" on public.challenge_group_members
  for delete to authenticated
  using (user_id = (select auth.uid()));

create policy "Members see the challenges" on public.challenges
  for select to authenticated
  using (group_id in (select private.challenge_group_ids()));

create policy "Members see the progress" on public.challenge_progress
  for select to authenticated
  using (group_id in (select private.challenge_group_ids()));

-- Progress counts from a day before the week, for time zones ahead of UTC, to
-- two days after it, for the last night and phones that were offline.
create function private.is_challenge_open(week date) returns boolean
language sql stable set search_path = ''
as $$
  select (now() at time zone 'utc')::date between week - 1 and week + 8;
$$;

grant execute on function private.is_challenge_open(date) to authenticated;

create policy "Members add their own progress" on public.challenge_progress
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and group_id in (select private.challenge_group_ids())
    and private.is_challenge_open(week)
  );

create policy "Members change their own progress" on public.challenge_progress
  for update to authenticated
  using (user_id = (select auth.uid()) and private.is_challenge_open(week))
  with check (
    user_id = (select auth.uid())
    and group_id in (select private.challenge_group_ids())
    and private.is_challenge_open(week)
  );

create function private.delete_empty_challenge_group() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- Waits for anyone else who is leaving right now, as in a shared inn.
  perform from public.challenge_groups where id = old.group_id for update;
  delete from public.challenge_groups
  where id = old.group_id
    and not exists (
      select from public.challenge_group_members where group_id = old.group_id
    );
  return null;
end;
$$;

create trigger delete_empty_challenge_group after delete on public.challenge_group_members
  for each row execute function private.delete_empty_challenge_group();

-- Everyone whose name the signed-in user may see.
create function private.known_user_ids() returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select (select auth.uid())
  union
  select private.friend_ids()
  union
  select user_id from public.shared_inn_members
  where inn_id = (select private.shared_inn_id())
  union
  select user_id from public.challenge_group_members
  where group_id in (select private.challenge_group_ids());
$$;

grant execute on function private.known_user_ids() to authenticated;

create policy "Users see themselves and people they know" on public.profiles
  for select to authenticated
  using (id in (select private.known_user_ids()));
