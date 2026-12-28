-- Counts how often a user calls an Edge Function that costs money.
create table private.function_uses (
  user_id uuid not null references public.profiles (id) on delete cascade,
  function_name text not null,
  day date not null,
  uses integer not null,
  primary key (user_id, function_name)
);

alter table private.function_uses enable row level security;

-- The same for all users together. Anyone can get a new user for free, so a
-- limit per user does not limit the cost.
create table private.function_totals (
  function_name text primary key,
  day date not null,
  uses integer not null
);

alter table private.function_totals enable row level security;

-- Counts one use. Returns false, and counts nothing, once this user or all
-- users together have reached their limit for today (UTC).
create function public.count_function_use(
  for_user uuid,
  used_function text,
  user_limit integer,
  total_limit integer
) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  today constant date := (now() at time zone 'utc')::date;
  total integer;
begin
  -- Locks the row, so calls that arrive together are counted one by one. The
  -- day never goes back, even if a call from just before midnight comes late.
  insert into private.function_totals as known (function_name, day, uses)
  values (used_function, today, 0)
  on conflict (function_name) do update
    set day = greatest(known.day, today),
        uses = case when known.day < today then 0 else known.uses end
  returning uses into total;

  -- A missing setting arrives as null. It must not remove the limit.
  if (user_limit >= 1 and total < total_limit) is not true then
    return false;
  end if;

  insert into private.function_uses as known (user_id, function_name, day, uses)
  values (for_user, used_function, today, 1)
  on conflict (user_id, function_name) do update
    set day = greatest(known.day, today),
        uses = case when known.day < today then 1 else known.uses + 1 end
    where known.day < today or known.uses < user_limit;
  if not found then
    return false;
  end if;

  update private.function_totals set uses = uses + 1
  where function_name = used_function;
  return true;
end;
$$;

grant execute on function public.count_function_use(uuid, text, integer, integer)
  to service_role;
