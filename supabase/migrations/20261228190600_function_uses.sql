-- Counts how often a user calls an Edge Function that costs money.
create table private.function_uses (
  user_id uuid not null references public.profiles (id) on delete cascade,
  function_name text not null,
  day date not null,
  uses integer not null,
  primary key (user_id, function_name)
);

alter table private.function_uses enable row level security;

-- Counts one use. Returns false, and counts nothing, once the user has reached
-- the limit for today (UTC).
create function public.count_function_use(
  for_user uuid,
  used_function text,
  daily_limit integer
) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  today constant date := (now() at time zone 'utc')::date;
begin
  if daily_limit < 1 then
    return false;
  end if;
  insert into private.function_uses as known (user_id, function_name, day, uses)
  values (for_user, used_function, today, 1)
  on conflict (user_id, function_name) do update
    set day = today,
        uses = case when known.day = today then known.uses + 1 else 1 end
    where known.day <> today or known.uses < daily_limit;
  return found;
end;
$$;

grant execute on function public.count_function_use(uuid, text, integer) to service_role;
