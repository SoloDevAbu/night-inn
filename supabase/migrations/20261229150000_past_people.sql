-- People who are gone can still be blocked and reported for a while. Otherwise
-- someone with a bad name could leave before anybody reports it, and a user who
-- ends a friendship first would lose the way to block.

-- One row for each side: whom [user_id] knew until [parted_on].
create table private.past_people (
  user_id uuid not null references public.profiles (id) on delete cascade,
  person_id uuid not null references public.profiles (id) on delete cascade,
  -- Copies from that moment. What the person calls themselves later is none of
  -- the user's business any more.
  person_name private.display_name not null,
  -- Null if they were not friends, because only friends see it.
  inn_name private.display_name,
  -- The groups and the shared inn that both were in.
  shared_names text[] not null default '{}',
  parted_on date not null default (now() at time zone 'utc')::date,
  primary key (user_id, person_id)
);

create index on private.past_people (person_id);
create index on private.past_people (parted_on);
alter table private.past_people enable row level security;

create function private.past_people_since() returns date
language sql stable set search_path = ''
as $$
  select (now() at time zone 'utc')::date - 30;
$$;

-- Remembers [others] and [person] for each other. Nobody is remembered whose
-- account is being deleted.
create function private.remember_people(
  person uuid,
  others uuid[],
  were_friends boolean,
  shared text[]
) returns void
language sql volatile set search_path = ''
as $$
  -- Someone else may be deleting the same ones, and there is no need to wait.
  delete from private.past_people where (user_id, person_id) in (
    select user_id, person_id from private.past_people
    where parted_on < private.past_people_since()
    for update skip locked
  );

  insert into private.past_people as known
    (user_id, person_id, person_name, inn_name, shared_names)
  select mine.id, theirs.id, theirs.display_name,
    case when were_friends then inn.name end, shared
  from public.profiles as mine
  join public.profiles as theirs
    on (mine.id = person and theirs.id = any (others))
    or (theirs.id = person and mine.id = any (others))
  left join public.inns as inn on inn.owner_id = theirs.id
  where mine.id <> theirs.id
  -- Always in the same order, so that two who leave at once cannot lock each
  -- other out.
  order by mine.id, theirs.id
  on conflict (user_id, person_id) do update set
    person_name = excluded.person_name,
    inn_name = coalesce(excluded.inn_name, known.inn_name),
    shared_names = array(
      select distinct name
      from unnest(excluded.shared_names || known.shared_names) as name
      order by name limit 10
    ),
    parted_on = excluded.parted_on;
$$;

-- Before, because afterwards the two do not share an inn any more.
create function private.remember_friend() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform private.remember_people(old.user_a, array[old.user_b], true, array(
    select name::text from public.shared_inns where id in (
      select inn_id from public.shared_inn_members
      where user_id in (old.user_a, old.user_b)
      group by inn_id having count(*) = 2
    )
  ));
  return old;
end;
$$;

create trigger remember_friend before delete on public.friendships
  for each row execute function private.remember_friend();

create function private.remember_group() returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  -- Members who leave at once would each miss the other, or lock each other out.
  perform from public.challenge_groups where id = old.group_id for update;
  perform private.remember_people(
    old.user_id,
    array(
      select user_id from public.challenge_group_members
      where group_id = old.group_id and user_id <> old.user_id
    ),
    false,
    array(select name::text from public.challenge_groups where id = old.group_id)
  );
  return old;
end;
$$;

create trigger remember_group before delete on public.challenge_group_members
  for each row execute function private.remember_group();

-- Whom the signed-in user knew in the last 30 days and does not know any more,
-- the latest first. It does not say when or how they parted, and looks the same
-- if the other one blocked the user.
create function public.past_people()
returns table (id uuid, display_name text, inn_name text)
language plpgsql stable security definer set search_path = ''
as $$
#variable_conflict use_column
declare
  me constant uuid := private.signed_in_user();
begin
  return query
    select person_id, person_name::text, past.inn_name::text
    from private.past_people as past
    where user_id = me
      and parted_on >= private.past_people_since()
      and person_id not in (select private.known_user_ids())
      and person_id not in (
        select blocked_id from public.friend_blocks where blocker_id = me
      )
    order by parted_on desc, person_name::text, person_id;
end;
$$;

grant execute on function public.past_people() to authenticated;

-- As before, and now for people from the last 30 days as well. The names of
-- those are the ones that the user knew.
create or replace function public.block_person(person uuid, report_reason text default null)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me constant uuid := private.signed_in_user();
  common_groups uuid[];
  is_known boolean;
  past private.past_people;
begin
  perform private.lock_people(me, person);
  is_known := person in (select private.known_user_ids());
  select * into past from private.past_people
  where user_id = me and person_id = person
    and parted_on >= private.past_people_since();
  -- Only someone whom the user can see, so that nobody can look up the name
  -- that belongs to an id. Again is fine, since an answer can get lost.
  if person is null or person = me or not (
    is_known
    or past.person_id is not null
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
  select me, id, case when is_known then display_name else past.person_name end,
    -- Only friends can see the inn, and blocking must not show more.
    case when id in (select private.friend_ids()) then inns.name else past.inn_name end,
    array(
      select name::text from public.challenge_groups
      where challenge_groups.id = any (common_groups)
      union
      select name::text from public.shared_inns
      join public.shared_inn_members on inn_id = shared_inns.id
      where user_id = person and inn_id = private.shared_inn_id()
      union
      select unnest(past.shared_names)
      order by 1
    )
  from public.profiles left join public.inns on owner_id = id
  where id = person and (is_known or past.person_id is not null)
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
