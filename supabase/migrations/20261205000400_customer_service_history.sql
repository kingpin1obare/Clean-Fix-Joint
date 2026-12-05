-- Customer service history for Clean Fix Joint. Run after profiles and reviews migrations.
create table if not exists public.customer_services (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 customer_name text not null default '', phone text not null,
 service text not null check (char_length(service) between 2 and 100),
 category text not null check (category in ('Barbering','Beauty')),
 price numeric(10,2) not null check (price >= 0), staff text not null default 'First available',
 appointment_date date not null, appointment_time text, notes text not null default '',
 status text not null default 'pending' check (status in ('pending','confirmed','completed','cancelled')),
 created_at timestamptz not null default now()
);
alter table public.customer_services enable row level security;
revoke all on public.customer_services from anon, public;
grant select, insert, update on public.customer_services to authenticated;
drop policy if exists "Customers can view their own service history" on public.customer_services;
create policy "Customers can view their own service history" on public.customer_services for select to authenticated using (auth.uid()=user_id);
drop policy if exists "Customers can request their own services" on public.customer_services;
create policy "Customers can request their own services" on public.customer_services for insert to authenticated with check (auth.uid()=user_id and exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='customer'));
drop policy if exists "Admin can manage customer services" on public.customer_services;
create policy "Admin can manage customer services" on public.customer_services for all to authenticated using (lower(coalesce(auth.jwt()->>'email',''))='obareking@gmail.com') with check (lower(coalesce(auth.jwt()->>'email',''))='obareking@gmail.com');
create index if not exists customer_services_user_date_idx on public.customer_services(user_id,appointment_date desc);
alter table public.service_reviews add column if not exists booking_id uuid references public.customer_services(id) on delete cascade;
create unique index if not exists service_reviews_booking_id_unique on public.service_reviews(booking_id) where booking_id is not null;
drop policy if exists "Customers can submit their own reviews" on public.service_reviews;
create policy "Customers can review their completed services" on public.service_reviews for insert to authenticated with check (
 auth.uid()=user_id and booking_id is not null and exists (
  select 1 from public.customer_services cs where cs.id=booking_id and cs.user_id=auth.uid() and cs.status='completed'
 )
);
