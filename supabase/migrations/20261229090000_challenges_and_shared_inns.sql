-- Joining challenge groups and running an inn with a partner. The tables came
-- with earlier migrations. Here are the functions that add people and change
-- what they share, and what a block means for both.

-- A phone that was replaced holds a valid token for up to an hour, see
-- `private.has_live_session()`.
create policy "Only while signed in" on public.shared_inns
  as restrictive for all to authenticated
  using ((select private.has_live_session()));
create policy "Only while signed in" on public.shared_inn_members
  as restrictive for all to authenticated
  using ((select private.has_live_session()));
create policy "Only while signed in" on public.shared_inn_areas
  as restrictive for all to authenticated
  using ((select private.has_live_session()));
create policy "Only while signed in" on public.shared_inn_decorations
  as restrictive for all to authenticated
  using ((select private.has_live_session()));
create policy "Only while signed in" on public.challenge_groups
  as restrictive for all to authenticated
  using ((select private.has_live_session()));
create policy "Only while signed in" on public.challenge_group_members
  as restrictive for all to authenticated
  using ((select private.has_live_session()));
create policy "Only while signed in" on public.challenges
  as restrictive for all to authenticated
  using ((select private.has_live_session()));
create policy "Only while signed in" on public.challenge_progress
  as restrictive for all to authenticated
  using ((select private.has_live_session()))
  with check ((select private.has_live_session()));

-- Exact times would tell the others when somebody is awake.
revoke select on
  public.shared_inns,
  public.shared_inn_members,
  public.challenge_groups,
  public.challenge_group_members
  from authenticated;
grant select (id, name, coins) on public.shared_inns to authenticated;
grant select (user_id, inn_id, seat) on public.shared_inn_members to authenticated;
grant select (id, name) on public.challenge_groups to authenticated;
grant select (group_id, user_id, seat) on public.challenge_group_members to authenticated;

--------------------------------------------------------------------------------
-- Challenge groups

-- Whoever has the code of a group can join it. Every member can hand it out.
create table private.challenge_group_codes (
  group_id uuid primary key references public.challenge_groups (id) on delete cascade,
  code text not null unique,
  expires_at timestamptz not null
);

alter table private.challenge_group_codes enable row level security;

create function private.count_groups(person uuid) returns bigint
language sql stable set search_path = ''
as $$
  select count(*) from public.challenge_group_members where user_id = person;
$$;

-- Starts a group with the user in it. Returns `created`, `too_many_groups` or
-- `too_many_tries`.
create function public.create_challenge_group(name text) returns text
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_variable
declare
  me constant uuid := private.signed_in_user();
  new_group uuid;
begin
  -- Two calls at once must not both find room for one more.
  perform private.lock_people(me, me);
  if private.count_groups(me) >= 3 then
    return 'too_many_groups';
  elsif not public.count_function_use(me, 'create_challenge_group', 10, 100000) then
    return 'too_many_tries';
  end if;
  insert into public.challenge_groups (name) values (name) returning id into new_group;
  insert into public.challenge_group_members (group_id, user_id, seat)
  values (new_group, me, 1);
  return 'created';
end;
$$;

-- The code of a group that the user is in. It stays the same until it runs out
-- or a member wants another one, as with friend codes.
create function public.challenge_group_code(of_group uuid, renew boolean default false)
returns table (code text, expires_at timestamptz)
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.signed_in_user();
  if (of_group in (select private.challenge_group_ids())) is not true then
    raise insufficient_privilege using message = 'Not your group';
  end if;
  insert into private.challenge_group_codes as known (group_id, code, expires_at)
  values (of_group, private.new_friend_code(), now() + interval '7 days')
  on conflict (group_id) do update
    set code = excluded.code, expires_at = excluded.expires_at
    where renew or known.expires_at < now() + interval '1 day';
  return query
    select known.code, known.expires_at from private.challenge_group_codes as known
    where known.group_id = of_group;
end;
$$;

-- Lets the user into the group with this code. Returns what came of it, see
-- `add_friend()`.
create function public.join_challenge_group(code text) returns text
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_variable
declare
  me constant uuid := private.signed_in_user();
  typed constant text := translate(
    regexp_replace(upper(left(code, 100)), '[^0-9A-Z]', '', 'g'), 'OIL', '011'
  );
  found_group uuid;
  free_seat smallint;
begin
  if not public.count_function_use(me, 'join_challenge_group', 20, 100000) then
    return 'too_many_tries';
  end if;

  -- First the person, then the group, like everything here that locks both. A
  -- member who blocks this user right now holds the lock on the person, so one
  -- of the two sees what the other did.
  perform private.lock_people(me, me);
  select known.group_id into found_group from private.challenge_group_codes as known
  where known.code = typed and known.expires_at > now();
  perform from public.challenge_groups where id = found_group for update;
  if not found then
    return 'unknown_code';
  elsif exists (
    select from public.challenge_group_members
    where group_id = found_group and user_id = me
  ) then
    return 'already_in';
  elsif exists (
    select from public.challenge_group_members
    join public.friend_blocks on blocker_id = user_id and blocked_id = me
    where group_id = found_group
  ) then
    -- Not a word about the block.
    return 'unknown_code';
  elsif exists (
    select from public.challenge_group_members
    join public.friend_blocks on blocker_id = me and blocked_id = user_id
    where group_id = found_group
  ) then
    return 'blocked';
  elsif private.count_groups(me) >= 3 then
    return 'too_many_groups';
  end if;

  select min(seat) into free_seat from generate_series(1, 8) as seat
  where seat not in (
    select member.seat from public.challenge_group_members as member
    where member.group_id = found_group
  );
  if free_seat is null then
    return 'full';
  end if;
  insert into public.challenge_group_members (group_id, user_id, seat)
  values (found_group, me, free_seat);
  return 'joined';
end;
$$;

-- How many nights of the week a challenge asks of each member.
create function private.nights_per_member(kind text) returns smallint
language sql immutable set search_path = ''
as $$
  select case kind when 'calm_nights' then 5 else 4 end::smallint;
$$;

-- Whether someone who joined then can still add nights to this week. If not, the
-- target must not count on them either.
create function private.joined_before(joined_at timestamptz, in_week date) returns boolean
language sql immutable set search_path = ''
as $$
  select (joined_at at time zone 'utc')::date <= in_week + 6;
$$;

-- Gives every group of the user that has company a challenge for the week that
-- begins on this Monday. The app calls it when one is missing, so nothing has
-- to run for groups that nobody looks at.
create function public.start_challenges(this_week date) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.signed_in_user();
  if this_week is null
    or extract(isodow from this_week) <> 1
    -- Somewhere on Earth it is this week.
    or (now() at time zone 'utc')::date not between this_week - 1 and this_week + 7
  then
    raise check_violation using message = 'Not this week';
  end if;
  -- Nobody can join or leave while the target is set.
  perform from public.challenge_groups
  where id in (select private.challenge_group_ids())
  order by id for no key update;
  insert into public.challenges (group_id, week, kind, target)
  select group_id, this_week, new_kind, members * private.nights_per_member(new_kind)
  from (
    select
      group_id,
      count(*) as members,
      -- Another one every week, and not the same one for all groups.
      (array['good_nights', 'on_time_nights', 'calm_nights'])[
        ((this_week - date '2024-01-01') / 7 + get_byte(uuid_send(group_id), 0)) % 3 + 1
      ] as new_kind
    from public.challenge_group_members
    where group_id in (select private.challenge_group_ids())
      -- Last week is still open on a Monday, but not to those who came later.
      and private.joined_before(joined_at, this_week)
    group by group_id
    having count(*) >= 2
  ) as company
  on conflict do nothing;
end;
$$;

-- Keeps the target fair when somebody comes or goes. Until the first night
-- counts, it follows the size of the group. After that it can only shrink: a
-- newcomer has missed a part of the week, and whoever leaves takes their
-- nights along.
create function private.fit_challenges() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  changed_group constant uuid := coalesce(new.group_id, old.group_id);
begin
  -- Two members who leave at once have to count each other.
  perform from public.challenge_groups where id = changed_group for update;
  update public.challenges as challenge
  set target = case
    when exists (
      select from public.challenge_progress as progress
      where progress.group_id = challenge.group_id
        and progress.week = challenge.week
        and progress.nights > 0
    ) then least(target, members * private.nights_per_member(kind))
    else members * private.nights_per_member(kind)
  end
  from (
    select week as of_week, (
      select count(*) from public.challenge_group_members as member
      where member.group_id = changed_group
        and private.joined_before(member.joined_at, week)
    ) as members
    from public.challenges
    where group_id = changed_group and private.is_challenge_open(week)
  ) as part
  -- Without anyone left there is nothing to win.
  where challenge.group_id = changed_group and week = of_week and members > 0;
  return null;
end;
$$;

create trigger fit_challenges after insert or delete on public.challenge_group_members
  for each row execute function private.fit_challenges();

-- Whether the user was in the group before the week was over. Otherwise a
-- newcomer could win a week that the group had lost.
create function private.took_part(in_group uuid, in_week date) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select from public.challenge_group_members
    where group_id = in_group
      and user_id = (select auth.uid())
      and private.joined_before(joined_at, in_week)
  );
$$;

grant execute on function private.took_part(uuid, date) to authenticated;

create policy "Members count from the week they joined" on public.challenge_progress
  as restrictive for insert to authenticated
  with check (private.took_part(group_id, week));

--------------------------------------------------------------------------------
-- The shared inn

-- Goes up with every change to the rooms and decorations. The app sends the one
-- that it has seen, so that a change is made to what the user was looking at,
-- and is never made twice when an answer got lost.
alter table public.shared_inns
  add column version integer not null default 0,
  add constraint shared_inns_coins_limit check (coins <= 1000000);
grant select (version) on public.shared_inns to authenticated;

-- A copy of a piece has the origin of the first one. So two inns that were one
-- before can become one again without doubling what is in them.
alter table public.shared_inn_decorations
  add column origin uuid not null default gen_random_uuid();

-- Leaving goes through `leave_partner()`, which lets nobody lose their inn.
drop policy "Partners leave on their own" on public.shared_inn_members;
revoke delete on public.shared_inn_members from authenticated;

-- Coins that arrived, so that sending them again after a lost answer does no
-- harm.
create table private.shared_inn_payments (
  id uuid primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  paid_on date not null
);

create index on private.shared_inn_payments (user_id);
alter table private.shared_inn_payments enable row level security;

-- A friend who was asked to become the partner. Only one at a time.
create table public.shared_inn_invitations (
  inn_id uuid primary key references public.shared_inns (id) on delete cascade,
  inviter_id uuid not null references public.profiles (id) on delete cascade,
  invited_id uuid not null references public.profiles (id) on delete cascade,
  check (inviter_id <> invited_id)
);

create index on public.shared_inn_invitations (inviter_id);
create index on public.shared_inn_invitations (invited_id);

alter table public.shared_inn_invitations enable row level security;
grant select, delete on public.shared_inn_invitations to authenticated;

create policy "Only while signed in" on public.shared_inn_invitations
  as restrictive for all to authenticated
  using ((select private.has_live_session()));

create policy "Both see an invitation" on public.shared_inn_invitations
  for select to authenticated
  using ((select auth.uid()) in (inviter_id, invited_id));

create policy "Both can take an invitation back" on public.shared_inn_invitations
  for delete to authenticated
  using ((select auth.uid()) in (inviter_id, invited_id));

-- Which nights have done something to a shared inn, so that each does it once.
-- The partner sees only what it did.
create table private.shared_inn_nights (
  user_id uuid not null references public.profiles (id) on delete cascade,
  night date not null,
  primary key (user_id, night)
);

alter table private.shared_inn_nights enable row level security;

-- Opens an inn that waits for a partner. If the user has one already, such as
-- when the last answer got lost, nothing happens.
create function public.open_shared_inn(name text) returns void
language plpgsql security definer set search_path = ''
as $$
#variable_conflict use_variable
declare
  me constant uuid := private.signed_in_user();
  new_inn uuid;
begin
  perform private.lock_people(me, me);
  if private.shared_inn_id() is not null then
    return;
  end if;
  insert into public.shared_inns (name) values (name) returning id into new_inn;
  insert into public.shared_inn_members (user_id, inn_id, seat) values (me, new_inn, 1);
  insert into public.shared_inn_areas (inn_id, area)
  values (new_inn, 'lobby'), (new_inn, 'bedrooms');
end;
$$;

-- Locks the shared inn of this person and returns its id, or null without one.
-- While this waits for the lock, the person can move out, also because a
-- friendship ends. Whoever moves out holds the same lock, so a second look tells.
create function private.lock_shared_inn(person uuid) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  locked uuid;
  now_in uuid;
begin
  loop
    select inn_id into now_in from public.shared_inn_members where user_id = person;
    exit when now_in is not distinct from locked;
    perform from public.shared_inns where id = now_in for update;
    locked := now_in;
  end loop;
  return locked;
end;
$$;

-- Asks a friend to become the partner, in place of whoever was asked before.
-- Returns `invited`, `not_friends`, `no_inn`, `full` or `too_many_tries`.
create function public.invite_partner(friend uuid) returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  my_inn uuid;
begin
  if not public.count_function_use(me, 'invite_partner', 20, 100000) then
    return 'too_many_tries';
  end if;
  perform private.lock_people(me, friend);
  -- If the friendship ends right now, that waits, and then finds the
  -- invitation.
  perform from public.friendships
  where user_a = least(me, friend) and user_b = greatest(me, friend)
  for key share;
  if not found then
    return 'not_friends';
  end if;
  my_inn := private.lock_shared_inn(me);
  if my_inn is null then
    return 'no_inn';
  end if;
  if (select count(*) from public.shared_inn_members where inn_id = my_inn) > 1 then
    return 'full';
  end if;
  insert into public.shared_inn_invitations (inn_id, inviter_id, invited_id)
  values (my_inn, me, friend)
  on conflict (inn_id) do update
    set inviter_id = excluded.inviter_id, invited_id = excluded.invited_id;
  return 'invited';
end;
$$;

-- Brings everything from one inn into another, so that nobody loses what they
-- have built when they move in with a partner. The better one of each room
-- stays, and the decorations go into storage.
create function private.move_into(old_inn uuid, new_inn uuid) returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update public.shared_inns as target
  set coins = least(target.coins + source.coins, 1000000),
    -- Higher than what any app has seen of either.
    version = greatest(target.version, source.version) + 1
  from public.shared_inns as source
  where target.id = new_inn and source.id = old_inn;
  insert into public.shared_inn_areas as known (inn_id, area, level, damage)
  select new_inn, area, level, damage from public.shared_inn_areas
  where inn_id = old_inn
  on conflict (inn_id, area) do update
    set level = greatest(known.level, excluded.level),
      damage = least(known.damage, excluded.damage);
  update public.shared_inn_decorations as piece
  set inn_id = new_inn, area = null, x = null, y = null
  where inn_id = old_inn
    and not exists (
      select from public.shared_inn_decorations as known
      where known.inn_id = new_inn and known.origin = piece.origin
    );
end;
$$;

-- Accepts an invitation. An inn that the user has alone moves in with all it
-- holds, and one with a partner has to be left first. Returns `joined`, `gone` or
-- `has_partner`.
create function public.join_shared_inn(inviter uuid) returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  my_inn uuid;
  new_inn uuid;
begin
  perform private.lock_people(me, inviter);
  perform from public.friendships
  where user_a = least(me, inviter) and user_b = greatest(me, inviter)
  for key share;
  if not found then
    return 'gone';
  end if;
  -- As in `lock_shared_inn()`, but both at once and always in the same order.
  loop
    my_inn := private.shared_inn_id();
    select inn_id into new_inn from public.shared_inn_members where user_id = inviter;
    perform from public.shared_inns where id in (my_inn, new_inn) order by id for update;
    exit when my_inn is not distinct from private.shared_inn_id()
      and new_inn is not distinct from (
        select inn_id from public.shared_inn_members where user_id = inviter
      );
  end loop;
  if my_inn = new_inn then
    -- The first answer got lost.
    return 'joined';
  end if;
  delete from public.shared_inn_invitations
  where inn_id = new_inn and inviter_id = inviter and invited_id = me;
  if not found then
    return 'gone';
  elsif (select count(*) from public.shared_inn_members where inn_id = my_inn) > 1 then
    -- Asking again after leaving should work, so the invitation stays.
    insert into public.shared_inn_invitations (inn_id, inviter_id, invited_id)
    values (new_inn, inviter, me);
    return 'has_partner';
  end if;
  if my_inn is not null then
    perform private.move_into(my_inn, new_inn);
  end if;
  delete from public.shared_inn_members where user_id = me;
  insert into public.shared_inn_members (user_id, inn_id, seat)
  select me, new_inn, min(free) from generate_series(1, 2) as free
  where free not in (
    select seat from public.shared_inn_members where inn_id = new_inn
  );
  return 'joined';
end;
$$;

-- Ends a partnership. Nobody should lose an inn over that, so this person moves
-- to a copy and the partner keeps the old one. Only the coins are split, because
-- they would double each time that the two leave and come back. Someone without a
-- partner stays where they are.
create function private.leave_partner(person uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  old_inn constant uuid := private.lock_shared_inn(person);
  new_inn uuid;
begin
  if not exists (
    select from public.shared_inn_members where inn_id = old_inn and user_id <> person
  ) then
    return;
  end if;
  insert into public.shared_inns (name, coins, version)
  -- A change that this person has sent twice must not match the copy.
  select name, coins / 2, version + 1 from public.shared_inns where id = old_inn
  returning id into new_inn;
  update public.shared_inns set coins = coins - coins / 2 where id = old_inn;
  insert into public.shared_inn_areas (inn_id, area, level, damage)
  select new_inn, area, level, damage from public.shared_inn_areas where inn_id = old_inn;
  insert into public.shared_inn_decorations
    (inn_id, decoration_id, area, x, y, origin)
  select new_inn, decoration_id, area, x, y, origin
  from public.shared_inn_decorations where inn_id = old_inn;
  update public.shared_inn_members set inn_id = new_inn, seat = 1 where user_id = person;
end;
$$;

create function public.leave_partner() returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
begin
  perform private.lock_people(me, me);
  perform private.leave_partner(me);
end;
$$;

-- Locks the user's shared inn for a change, and pays for it. Returns null if
-- all is well, and otherwise the answer for the app. `gone` means that the user
-- has no shared inn, `changed` that it is not as the user saw it.
create function private.pay_from_shared_inn(seen_version integer, price integer)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  my_inn uuid;
  inn public.shared_inns;
begin
  if (price between 0 and 100000) is not true then
    raise check_violation using message = 'Not a price';
  end if;
  -- On its own, because one statement does not see an inn that came after it
  -- started.
  my_inn := private.lock_shared_inn(auth.uid());
  select * into inn from public.shared_inns where id = my_inn;
  if inn.id is null then
    return 'gone';
  elsif inn.version is distinct from seen_version then
    return 'changed';
  elsif inn.coins < price then
    return 'not_enough_coins';
  end if;
  update public.shared_inns set coins = coins - price, version = version + 1
  where id = inn.id;
  return null;
end;
$$;

-- Opens, upgrades or repairs an area. The app knows the rules and the prices.
-- Whoever cheats only fools themselves and their partner. But nothing here can
-- take away what the two have built. Returns `saved`, or an answer of
-- `private.pay_from_shared_inn()`.
create function public.save_shared_area(
  seen_version integer,
  price integer,
  area_id text,
  new_level integer,
  new_damage integer
) returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  my_inn uuid;
  problem text;
  old public.shared_inn_areas;
begin
  perform private.lock_people(me, me);
  problem := private.pay_from_shared_inn(seen_version, price);
  if problem is not null then
    return problem;
  end if;
  my_inn := private.shared_inn_id();
  select * into old from public.shared_inn_areas where inn_id = my_inn and area = area_id;
  if (case
    when old.area is null then new_level = 1 and new_damage = 0
    else new_level between old.level and old.level + 1
      and new_damage between 0 and old.damage
  end) is not true then
    raise check_violation using message = 'Not a step forward';
  end if;
  insert into public.shared_inn_areas (inn_id, area, level, damage)
  values (my_inn, area_id, new_level, new_damage)
  on conflict (inn_id, area) do update
    set level = excluded.level, damage = excluded.damage;
  return 'saved';
end;
$$;

-- Adds a decoration, or moves one that is there. Without a place it goes into
-- storage. Returns the same as `save_shared_area()`.
create function public.save_shared_decoration(
  seen_version integer,
  price integer,
  piece uuid,
  decoration text,
  in_area text default null,
  at_x integer default null,
  at_y integer default null
) returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  my_inn uuid;
  problem text;
begin
  perform private.lock_people(me, me);
  problem := private.pay_from_shared_inn(seen_version, price);
  if problem is not null then
    return problem;
  end if;
  my_inn := private.shared_inn_id();
  if in_area is not null and not exists (
    select from public.shared_inn_areas where inn_id = my_inn and area = in_area
  ) then
    raise check_violation using message = 'Not an open area';
  elsif at_x not between 0 and 99 or at_y not between 0 and 99 then
    raise check_violation using message = 'Not a place';
  end if;
  if (select count(*) from public.shared_inn_decorations where inn_id = my_inn) >= 500
    and not exists (
      select from public.shared_inn_decorations where id = piece and inn_id = my_inn
    )
  then
    raise check_violation using message = 'Too many decorations';
  end if;
  insert into public.shared_inn_decorations as known
    (id, inn_id, decoration_id, area, x, y)
  values (piece, my_inn, decoration, in_area, at_x, at_y)
  on conflict (id) do update
    set area = excluded.area, x = excluded.x, y = excluded.y
    where known.inn_id = my_inn and known.decoration_id = decoration;
  if not found then
    raise check_violation using message = 'Not your decoration';
  end if;
  return 'saved';
end;
$$;

-- Puts coins of the user into the shared purse. The wallet is on the phone, so
-- the app takes them out there. It makes up an id for each payment, and can send
-- the same one until it gets an answer. Returns false without a shared inn.
create function public.give_shared_coins(payment uuid, amount integer) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  today constant date := (now() at time zone 'utc')::date;
  my_inn uuid;
begin
  if (amount between 1 and 10000) is not true then
    raise check_violation using message = 'Not an amount';
  end if;
  perform private.lock_people(me, me);
  if exists (
    select from private.shared_inn_payments where id = payment and user_id = me
  ) then
    return true;
  end if;
  my_inn := private.lock_shared_inn(me);
  if my_inn is null then
    return false;
  end if;
  insert into private.shared_inn_payments (id, user_id, paid_on)
  values (payment, me, today);
  delete from private.shared_inn_payments where user_id = me and paid_on < today - 60;
  update public.shared_inns set coins = least(coins + amount, 1000000) where id = my_inn;
  return true;
end;
$$;

-- What a night of the user does to the shared inn. The app says how much, from
-- its own rules. Each night counts once, from the day the user moved in.
-- Returns whether it counted now.
create function public.add_shared_night(
  night_of date,
  earned integer,
  mended integer,
  broken integer
) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  today constant date := (now() at time zone 'utc')::date;
  -- As in the solo inn: some of every area always stays standing.
  most_damage constant integer := 80;
  my_inn uuid;
  moved_in date;
  hit text;
begin
  if (
    earned between 0 and 100 and mended between 0 and 40 and broken between 0 and 40
    and night_of between today - 8 and today + 1
  ) is not true then
    raise check_violation using message = 'Not a night';
  end if;
  perform private.lock_people(me, me);
  my_inn := private.lock_shared_inn(me);
  select (joined_at at time zone 'utc')::date into moved_in
  from public.shared_inn_members where user_id = me;
  -- The date is that of the evening, which can be a day behind UTC.
  if my_inn is null or night_of < moved_in - 1 then
    return false;
  end if;
  insert into private.shared_inn_nights (user_id, night) values (me, night_of)
  on conflict do nothing;
  if not found then
    return false;
  end if;
  delete from private.shared_inn_nights where user_id = me and night < today - 30;

  update public.shared_inns set coins = least(coins + earned, 1000000) where id = my_inn;
  if mended > 0 then
    select area into hit from public.shared_inn_areas
    where inn_id = my_inn and damage > 0 order by damage desc, area limit 1;
    update public.shared_inn_areas set damage = greatest(damage - mended, 0)
    where inn_id = my_inn and area = hit;
  end if;
  if broken > 0 then
    select area into hit from public.shared_inn_areas
    where inn_id = my_inn and damage < most_damage order by random() limit 1;
    update public.shared_inn_areas set damage = least(damage + broken, most_damage)
    where inn_id = my_inn and area = hit;
  end if;
  if hit is not null then
    update public.shared_inns set version = version + 1 where id = my_inn;
  end if;
  return true;
end;
$$;

--------------------------------------------------------------------------------
-- Friendships that end, and blocks

-- Partners are friends. So when a friendship ends, also through a block, the
-- partnership does too. To the other one it looks the same each time: the
-- partner has moved out.
create function private.end_partnership() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := auth.uid();
begin
  delete from public.shared_inn_invitations
  where (inviter_id, invited_id) in ((old.user_a, old.user_b), (old.user_b, old.user_a));
  -- Whoever deletes their account just goes.
  if me in (old.user_a, old.user_b)
    and exists (select from public.profiles where id = me)
    and (
      select count(distinct inn_id) = 1 and count(*) = 2
      from public.shared_inn_members where user_id in (old.user_a, old.user_b)
    )
  then
    perform private.leave_partner(me);
  end if;
  return null;
end;
$$;

create trigger end_partnership after delete on public.friendships
  for each row execute function private.end_partnership();

-- The names of the groups and of the inn that the two shared. Together with the
-- names of the person they are all the text that one user can show to another.
alter table public.friend_blocks
  add column shared_names text[] not null default '{}';
alter table private.friend_reports
  add column shared_names text[] not null default '{}';

-- As before, and now for people in the same challenge group as well. Whoever
-- blocks someone leaves the groups that both are in. Throwing the other one out
-- would tell them, and would let every member throw out every other.
create or replace function public.block_person(person uuid, report_reason text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  common_groups uuid[];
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

  common_groups := array(
    select group_id from public.challenge_group_members
    where user_id in (me, person)
    group by group_id having count(*) = 2
  );

  insert into public.friend_blocks
    (blocker_id, blocked_id, blocked_name, blocked_inn_name, shared_names)
  select me, id, display_name,
    -- Only friends can see the inn, and blocking must not show more.
    case when id in (select private.friend_ids()) then inns.name end,
    array(
      select name::text from public.challenge_groups
      where challenge_groups.id = any (common_groups)
      union
      select name::text from public.shared_inns
      join public.shared_inn_members on inn_id = shared_inns.id
      where user_id = person and inn_id = private.shared_inn_id()
      order by 1
    )
  from public.profiles left join public.inns on owner_id = id
  where id = person
  on conflict do nothing;

  -- Ends a partnership as well.
  delete from public.friendships
  where user_a = least(me, person) and user_b = greatest(me, person);
  -- They may still have it, and must not come back with it after an unblock.
  delete from private.friend_codes where user_id = me;
  -- Always in the same order, so that two who do this at once cannot lock each
  -- other out.
  perform from public.challenge_groups where id = any (common_groups)
  order by id for update;
  delete from public.challenge_group_members
  where user_id = me and group_id = any (common_groups);

  if report_reason is not null then
    insert into private.friend_reports (
      reporter_id, reported_id, reason, reported_name, reported_inn_name,
      shared_names, blocked_at
    )
    select me, person, report_reason, blocked_name, blocked_inn_name,
      shared_names, created_at
    from public.friend_blocks where blocker_id = me and blocked_id = person
    on conflict (reporter_id, reported_id, blocked_at) do update
      set reason = excluded.reason;
  end if;
end;
$$;

grant execute on function
  public.create_challenge_group(text),
  public.challenge_group_code(uuid, boolean),
  public.join_challenge_group(text),
  public.start_challenges(date),
  public.open_shared_inn(text),
  public.invite_partner(uuid),
  public.join_shared_inn(uuid),
  public.leave_partner(),
  public.save_shared_area(integer, integer, text, integer, integer),
  public.save_shared_decoration(integer, integer, uuid, text, text, integer, integer),
  public.give_shared_coins(uuid, integer),
  public.add_shared_night(date, integer, integer, integer)
  to authenticated;
