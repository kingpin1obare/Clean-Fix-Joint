-- Shop registration details for Clean Fix Joint owners.
-- Run this migration in Supabase SQL Editor.

create table if not exists public.shop_profiles (
  owner_id uuid primary key references public.profiles(id) on delete cascade,
  shop_name text not null check (char_length(trim(shop_name)) between 2 and 120),
  location text not null check (char_length(trim(location)) between 2 and 180),
  whatsapp_phone text not null check (char_length(trim(whatsapp_phone)) between 7 and 25),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.shop_profiles enable row level security;
revoke all on public.shop_profiles from public;
grant select, insert, update on public.shop_profiles to authenticated;

drop policy if exists "Owners can view their shop profile" on public.shop_profiles;
create policy "Owners can view their shop profile" on public.shop_profiles
for select to authenticated using (owner_id = auth.uid());

drop policy if exists "Owners can register their shop" on public.shop_profiles;
create policy "Owners can register their shop" on public.shop_profiles
for insert to authenticated with check (
  owner_id = auth.uid()
  and exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'owner' and p.approval_status = 'approved'
  )
);

drop policy if exists "Owners can update their shop profile" on public.shop_profiles;
create policy "Owners can update their shop profile" on public.shop_profiles
for update to authenticated using (owner_id = auth.uid())
with check (owner_id = auth.uid());

create or replace view public.public_shop_owners
with (security_barrier = true)
as
select
  p.id,
  p.full_name,
  coalesce(sp.shop_name, p.full_name || '''s shop') as shop_name,
  sp.location
from public.profiles p
left join public.shop_profiles sp on sp.owner_id = p.id
where p.role = 'owner'
  and p.approval_status = 'approved'
  and exists (
    select 1 from public.shop_services s
    where s.owner_id = p.id and s.active = true
  );

grant select on public.public_shop_owners to anon, authenticated;
