-- Becoming friends with a code, blocking and reporting people, and helping with
-- repairs. Friendships and gifts themselves came with the first migrations.

-- The signed-in user, for functions that change what friends share. A phone
-- that was replaced holds a valid token for up to an hour, see
-- `private.has_live_session()`.
create function private.signed_in_user() returns uuid
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not private.has_live_session() then
    raise insufficient_privilege using message = 'Not signed in';
  end if;
  return auth.uid();
end;
$$;

create policy "Only while signed in" on public.friendships
  as restrictive for all to authenticated
  using ((select private.has_live_session()));

create policy "Only while signed in" on public.gifts
  as restrictive for all to authenticated
  using ((select private.has_live_session()))
  with check ((select private.has_live_session()));

-- Whom the signed-in user never wants to hear from again.
create table public.friend_blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  -- Copies from the moment of blocking, because the two cannot see each other
  -- afterwards, and because a report has to show what the user saw.
  blocked_name private.display_name not null,
  blocked_inn_name private.display_name,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create index on public.friend_blocks (blocked_id);

alter table public.friend_blocks enable row level security;
grant select, delete on public.friend_blocks to authenticated;

create policy "Only while signed in" on public.friend_blocks
  as restrictive for all to authenticated
  using ((select private.has_live_session()));

-- The other one is never told.
create policy "Users see whom they blocked" on public.friend_blocks
  for select to authenticated
  using (blocker_id = (select auth.uid()));

create policy "Users take a block back" on public.friend_blocks
  for delete to authenticated
  using (blocker_id = (select auth.uid()));

-- For the owner of the app to look at. Names are the only text that one user
-- can show to another, so a report keeps them as they were when the user
-- blocked the person. Each block can come with one report.
create table private.friend_reports (
  id uuid primary key default gen_random_uuid(),
  reported_id uuid not null references public.profiles (id) on delete cascade,
  reporter_id uuid references public.profiles (id) on delete set null,
  reason text not null check (reason in ('name', 'harassment', 'other')),
  reported_name private.display_name not null,
  reported_inn_name private.display_name,
  blocked_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (reporter_id, reported_id, blocked_at)
);

create index on private.friend_reports (reported_id);
alter table private.friend_reports enable row level security;

-- Whoever has this code becomes a friend, so handing it over is the consent of
-- its owner, and typing it in is the consent of the other one.
create table private.friend_codes (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  code text not null unique,
  expires_at timestamptz not null
);

alter table private.friend_codes enable row level security;

-- 40 random bits. The letters I, L, O and U are left out, because they look
-- like others or make up rude words.
create function private.new_friend_code() returns text
language sql volatile set search_path = ''
as $$
  -- A random uuid has a few fixed bits, which hashing spreads out.
  with random as (select sha256(uuid_send(gen_random_uuid())) as bytes)
  select string_agg(
    substr('0123456789ABCDEFGHJKMNPQRSTVWXYZ', get_byte(bytes, place) % 32 + 1, 1),
    '' order by place
  )
  from random, generate_series(0, 7) as place;
$$;

-- The user's code. It stays the same until it runs out or the user wants
-- another one, which makes the old one worthless.
create function public.friend_code(renew boolean default false)
returns table (code text, expires_at timestamptz)
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
begin
  insert into private.friend_codes as known (user_id, code, expires_at)
  values (me, private.new_friend_code(), now() + interval '7 days')
  on conflict (user_id) do update
    set code = excluded.code, expires_at = excluded.expires_at
    -- One that is about to run out would be gone before a friend uses it.
    where renew or known.expires_at < now() + interval '1 day';
  return query
    select known.code, known.expires_at from private.friend_codes as known
    where known.user_id = me;
end;
$$;

-- Everything that changes who may be friends locks both people first, always in
-- the same order, so that limits hold and a block cannot be overtaken.
create function private.lock_people(one uuid, other uuid) returns void
language sql volatile set search_path = ''
as $$
  select from public.profiles where id in (one, other)
  order by id for no key update;
$$;

create function private.count_friends(person uuid) returns bigint
language sql stable set search_path = ''
as $$
  select count(*) from public.friendships where person in (user_a, user_b);
$$;

-- Makes a friend. Returns what came of it instead of raising an error, because
-- an error would also take back the count of tries.
create function public.add_friend(code text) returns text
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_variable
declare
  me constant uuid := private.signed_in_user();
  max_friends constant integer := 30;
  -- People type what they see.
  typed constant text := translate(
    regexp_replace(upper(left(code, 100)), '[^0-9A-Z]', '', 'g'), 'OIL', '011'
  );
  friend uuid;
begin
  -- Nobody can try out codes.
  if not public.count_function_use(me, 'add_friend', 20, 100000) then
    return 'too_many_tries';
  end if;

  select known.user_id into friend from private.friend_codes as known
  where known.code = typed and known.expires_at > now();
  if friend is null then
    return 'unknown_code';
  elsif friend = me then
    return 'own_code';
  end if;

  perform private.lock_people(me, friend);
  if exists (
    select from public.friend_blocks where blocker_id = me and blocked_id = friend
  ) then
    return 'blocked';
  elsif exists (
    select from public.friend_blocks where blocker_id = friend and blocked_id = me
  ) then
    -- Not a word about the block.
    return 'unknown_code';
  elsif friend in (select private.friend_ids()) then
    return 'already_friends';
  elsif private.count_friends(me) >= max_friends then
    return 'full';
  elsif private.count_friends(friend) >= max_friends then
    return 'friend_full';
  elsif not exists (
    select from private.friend_codes as known
    where known.user_id = friend and known.code = typed
  ) then
    -- The friend ended an earlier friendship a moment ago, and their code with
    -- it. The friendship is looked at first, so this cannot miss it.
    return 'unknown_code';
  end if;

  insert into public.friendships (user_a, user_b)
  values (least(me, friend), greatest(me, friend));
  return 'added';
end;
$$;

-- Ends the friendship with someone and keeps them from coming back. With a
-- reason, it also reports them to the owner of the app.
create function public.block_person(person uuid, report_reason text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
begin
  perform private.lock_people(me, person);
  -- Only someone whom the user can see, so that nobody can look up the name
  -- that belongs to an id. Again is fine, since an answer can get lost.
  if person is null or person = me or not (
    person in (select private.known_user_ids())
    or exists (
      select from public.friend_blocks where blocker_id = me and blocked_id = person
    )
  ) then
    raise insufficient_privilege using message = 'Not someone you know';
  end if;

  insert into public.friend_blocks
    (blocker_id, blocked_id, blocked_name, blocked_inn_name)
  select me, id, display_name, inns.name
  from public.profiles left join public.inns on owner_id = id
  where id = person
  on conflict do nothing;

  delete from public.friendships
  where user_a = least(me, person) and user_b = greatest(me, person);
  -- They may still have it, and must not come back with it after an unblock.
  delete from private.friend_codes where user_id = me;

  if report_reason is not null then
    insert into private.friend_reports
      (reporter_id, reported_id, reason, reported_name, reported_inn_name, blocked_at)
    select me, person, report_reason, blocked_name, blocked_inn_name, created_at
    from public.friend_blocks where blocker_id = me and blocked_id = person
    on conflict (reporter_id, reported_id, blocked_at) do update
      set reason = excluded.reason;
  end if;
end;
$$;

grant execute on function
  public.friend_code(boolean),
  public.add_friend(text),
  public.block_person(uuid, text)
  to authenticated;

create function private.clean_up_friendship() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- What was not opened goes with the friendship. The recipient could not see
  -- whom it is from any more, and may have good reasons not to want it.
  delete from public.gifts
  where opened_at is null
    and (sender_id, recipient_id) in ((old.user_a, old.user_b), (old.user_b, old.user_a));
  -- Whoever ends it does not want the other one to come back alone, with the
  -- code that they still have.
  delete from private.friend_codes
  where user_id = auth.uid() and user_id in (old.user_a, old.user_b);
  return null;
end;
$$;

create trigger clean_up_friendship after delete on public.friendships
  for each row execute function private.clean_up_friendship();

-- The policy for gifts looks at the friendship, but does not hold on to it. If
-- it ends while a gift is on its way, one of the two waits for the other here:
-- either the gift is refused, or ending the friendship takes it away.
create function private.hold_friendship() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform from public.friendships
  where user_a = least(new.sender_id, new.recipient_id)
    and user_b = greatest(new.sender_id, new.recipient_id)
  for key share;
  if not found then
    raise insufficient_privilege using message = 'Not friends any more';
  end if;
  return null;
end;
$$;

create trigger hold_friendship after insert on public.gifts
  for each row execute function private.hold_friendship();

-- Help with repairs travels like a gift. Its content is the area to mend.
alter table public.gifts
  drop constraint gifts_kind_check,
  add constraint gifts_kind_check check (kind in ('present', 'guest', 'prank', 'repair')),
  add constraint gifts_repair_check check (kind <> 'repair' or private.is_area_id(content_id));

-- The next one of a kind can come once the last one is opened. Otherwise they
-- would pile up for someone who takes a break from the app.
create unique index gifts_one_waiting on public.gifts (sender_id, recipient_id, kind)
  where opened_at is null;

-- Opened gifts are only kept for the limit of one per day.
create function private.forget_old_gifts() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  delete from public.gifts
  where sender_id = new.sender_id
    and recipient_id = new.recipient_id
    and kind = new.kind
    and opened_at is not null
    and sent_on < new.sent_on;
  return null;
end;
$$;

create trigger forget_old_gifts after insert on public.gifts
  for each row execute function private.forget_old_gifts();

-- Friends must not learn when somebody is awake. So they only see the days on
-- which a gift was sent and opened, and not when an inn last changed.
create or replace function private.stamp_opened_gift() returns trigger
language plpgsql set search_path = ''
as $$
begin
  -- The phone's clock may be wrong.
  if new.opened_at is not null then
    new.opened_at = date_trunc('day', now(), 'UTC');
  end if;
  return new;
end;
$$;

revoke select on public.gifts from authenticated;
grant select (id, sender_id, recipient_id, kind, content_id, sent_on, opened_at)
  on public.gifts to authenticated;

revoke select on public.inns from authenticated;
grant select (owner_id, name, areas, decorations, guests) on public.inns to authenticated;

-- The friends of the signed-in user, with all that the list in the app shows.
create view public.friend_list with (security_invoker = true) as
select
  friend.id,
  friend.display_name,
  inn.name as inn_name,
  -- What this friend cannot get from the user right now, because it was sent
  -- today or the last one is still waiting.
  array(
    select distinct gift.kind from public.gifts as gift
    where gift.sender_id = (select auth.uid())
      and gift.recipient_id = friend.id
      and (gift.opened_at is null or gift.sent_on = (now() at time zone 'utc')::date)
    order by gift.kind
  ) as sent_kinds
from public.friendships as friendship
join public.profiles as friend
  on friend.id in (friendship.user_a, friendship.user_b)
  and friend.id <> (select auth.uid())
left join public.inns as inn on inn.owner_id = friend.id;

grant select on public.friend_list to authenticated;
