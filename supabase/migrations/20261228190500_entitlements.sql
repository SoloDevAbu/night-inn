-- What a user has paid for, as last confirmed by the store. Only the server
-- writes these.
create table public.entitlements (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  -- Both null without a subscription.
  plan text check (plan in ('trial', 'monthly', 'yearly')),
  expires_at timestamptz,
  checked_at timestamptz not null default now(),
  check ((plan is null) = (expires_at is null))
);

-- Decoration packs. They are bought once and never run out.
create table public.owned_packs (
  user_id uuid not null references public.profiles (id) on delete cascade,
  pack_id private.content_id not null,
  primary key (user_id, pack_id)
);

alter table public.entitlements enable row level security;
alter table public.owned_packs enable row level security;

grant select on public.entitlements, public.owned_packs to authenticated;
grant select, insert, update, delete on public.entitlements, public.owned_packs to service_role;

create policy "Users see their own plan" on public.entitlements
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy "Users see their own packs" on public.owned_packs
  for select to authenticated
  using (user_id = (select auth.uid()));
