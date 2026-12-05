-- Owner-specific services, staff and customer bookings for Clean Fix Joint.
-- Run this migration in the Supabase SQL Editor after migration 0008.

create table if not exists public.shop_services (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  category text not null check (category in ('Barbering','Beauty')),
  name text not null check (char_length(trim(name)) between 2 and 100),
  description text not null default '',
  price numeric(10,2) not null check (price >= 0),
  duration_minutes integer not null default 30 check (duration_minutes between 5 and 600),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.shop_services enable row level security;
revoke all on public.shop_services from public;
grant select on public.shop_services to anon, authenticated;
grant insert, update, delete on public.shop_services to authenticated;
drop policy if exists "Public can view active shop services" on public.shop_services;
create policy "Public can view active shop services" on public.shop_services
for select to anon, authenticated using (active = true);
drop policy if exists "Owners can view all their shop services" on public.shop_services;
create policy "Owners can view all their shop services" on public.shop_services
for select to authenticated using (owner_id = auth.uid());
drop policy if exists "Owners can add their own shop services" on public.shop_services;
create policy "Owners can add their own shop services" on public.shop_services
for insert to authenticated with check (
 owner_id = auth.uid() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='owner' and p.approval_status='approved')
);
drop policy if exists "Owners can update their own shop services" on public.shop_services;
create policy "Owners can update their own shop services" on public.shop_services
for update to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
drop policy if exists "Owners can delete their own shop services" on public.shop_services;
create policy "Owners can delete their own shop services" on public.shop_services
for delete to authenticated using (owner_id=auth.uid());

create table if not exists public.shop_staff (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  full_name text not null check (char_length(trim(full_name)) between 2 and 80),
  role_title text not null default 'Staff member',
  phone text not null default '',
  active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.shop_staff enable row level security;
revoke all on public.shop_staff from public;
grant select on public.shop_staff to anon, authenticated;
grant insert, update, delete on public.shop_staff to authenticated;
drop policy if exists "Public can view active shop staff" on public.shop_staff;
create policy "Public can view active shop staff" on public.shop_staff
for select to anon, authenticated using (active=true);
drop policy if exists "Owners can view all their staff" on public.shop_staff;
create policy "Owners can view all their staff" on public.shop_staff
for select to authenticated using (owner_id=auth.uid());
drop policy if exists "Owners can add their own staff" on public.shop_staff;
create policy "Owners can add their own staff" on public.shop_staff
for insert to authenticated with check (
 owner_id=auth.uid() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='owner' and p.approval_status='approved')
);
drop policy if exists "Owners can update their own staff" on public.shop_staff;
create policy "Owners can update their own staff" on public.shop_staff
for update to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
drop policy if exists "Owners can remove their own staff" on public.shop_staff;
create policy "Owners can remove their own staff" on public.shop_staff
for delete to authenticated using (owner_id=auth.uid());

alter table public.customer_services
 add column if not exists owner_id uuid references public.profiles(id) on delete set null,
 add column if not exists shop_service_id uuid references public.shop_services(id) on delete set null,
 add column if not exists staff_id uuid references public.shop_staff(id) on delete set null;

drop policy if exists "Customers can view their own service history" on public.customer_services;
create policy "Customers can view their own service history" on public.customer_services
for select to authenticated using (auth.uid()=user_id);
drop policy if exists "Customers can request their own services" on public.customer_services;
create policy "Customers can request their own services" on public.customer_services
for insert to authenticated with check (
 auth.uid()=user_id and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='customer')
 and (
  (shop_service_id is null and owner_id is null)
  or exists(select 1 from public.shop_services s where s.id=shop_service_id and s.owner_id=customer_services.owner_id and s.active=true)
 )
);
drop policy if exists "Shop staff can manage customer services" on public.customer_services;
create policy "Owners can view their own customer bookings" on public.customer_services
for select to authenticated using (owner_id=auth.uid());
create policy "Owners can update their own customer bookings" on public.customer_services
for update to authenticated using (
 owner_id=auth.uid() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='owner' and p.approval_status='approved')
) with check (owner_id=auth.uid());
drop policy if exists "Admin can manage customer services" on public.customer_services;
create policy "Admin can manage customer services" on public.customer_services
for all to authenticated
using (lower(coalesce(auth.jwt()->>'email',''))='obarekingpin@gmail.com')
with check (lower(coalesce(auth.jwt()->>'email',''))='obarekingpin@gmail.com');

create index if not exists shop_services_owner_idx on public.shop_services(owner_id);
create index if not exists shop_staff_owner_idx on public.shop_staff(owner_id);
create index if not exists customer_services_owner_date_idx on public.customer_services(owner_id,appointment_date desc);
