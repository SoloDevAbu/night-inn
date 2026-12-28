-- One row per pair of friends. The app can read and end friendships, but not
-- start them: that takes the consent of both, which a function has to check.
create table public.friendships (
  user_a uuid not null references public.profiles (id) on delete cascade,
  user_b uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_a, user_b),
  -- Keeps the same pair from being stored twice.
  check (user_a < user_b)
);

create index on public.friendships (user_b);

alter table public.friendships enable row level security;
grant select, delete on public.friendships to authenticated;

create policy "Friends see their friendship" on public.friendships
  for select to authenticated
  using ((select auth.uid()) in (user_a, user_b));

create policy "Either friend can end it" on public.friendships
  for delete to authenticated
  using ((select auth.uid()) in (user_a, user_b));

-- Only ever answers for the signed-in user, so it reveals nothing about others.
create function private.friend_ids() returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select user_b from public.friendships where user_a = (select auth.uid())
  union all
  select user_a from public.friendships where user_b = (select auth.uid());
$$;

grant execute on function private.friend_ids() to authenticated;

-- Presents, visiting guests and prank monsters. There is no message field on
-- purpose: free text would need moderation.
create table public.gifts (
  -- Chosen by the app, so that sending again after a lost reply is harmless.
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles (id) on delete cascade,
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('present', 'guest', 'prank')),
  content_id private.content_id not null,
  sent_at timestamptz not null default now(),
  sent_on date not null generated always as ((sent_at at time zone 'utc')::date) stored,
  opened_at timestamptz,
  check (sender_id <> recipient_id),
  -- One of each kind per friend and day, so nobody can be flooded.
  unique (sender_id, recipient_id, kind, sent_on)
);

create index on public.gifts (recipient_id);

alter table public.gifts enable row level security;
grant select,
  insert (id, sender_id, recipient_id, kind, content_id),
  update (opened_at)
  on public.gifts to authenticated;

create policy "Sender and recipient see a gift" on public.gifts
  for select to authenticated
  using ((select auth.uid()) in (sender_id, recipient_id));

create policy "Users send gifts to friends" on public.gifts
  for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and recipient_id in (select private.friend_ids())
  );

-- An opened gift no longer matches, so of two phones that open the same gift
-- only one gets a row back and hands out the reward.
create policy "Recipients open a gift once" on public.gifts
  for update to authenticated
  using (recipient_id = (select auth.uid()) and opened_at is null)
  with check (recipient_id = (select auth.uid()) and opened_at is not null);

create function private.stamp_opened_gift() returns trigger
language plpgsql set search_path = ''
as $$
begin
  -- The phone's clock may be wrong.
  if new.opened_at is not null then
    new.opened_at = now();
  end if;
  return new;
end;
$$;

create trigger stamp_opened_gift before update on public.gifts
  for each row execute function private.stamp_opened_gift();
