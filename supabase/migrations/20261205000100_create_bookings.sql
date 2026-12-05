-- Clean Fix Joint: bookings table
-- Replace the email below with the exact administrator email used in Supabase Auth.
create extension if not exists pgcrypto;

create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  customer_name text not null check (char_length(customer_name) between 2 and 70),
  phone text not null check (char_length(phone) between 8 and 20),
  category text not null check (category in ('Barbering','Beauty')),
  service text not null,
  price integer not null check (price >= 0),
  staff text not null default 'First available',
  appointment_date date not null,
  appointment_time time not null,
  payment_preference text not null default 'Pay at the shop',
  notes text not null default '',
  status text not null default 'Pending'
    check (status in ('Pending','Confirmed','Completed','Cancelled')),
  created_at timestamptz not null default now()
);

create index if not exists bookings_appointment_idx
  on public.bookings (appointment_date, appointment_time);
create index if not exists bookings_created_at_idx
  on public.bookings (created_at desc);

alter table public.bookings enable row level security;
revoke all on public.bookings from anon, public;
grant select, update on public.bookings to authenticated;

drop policy if exists "Only Clean Fix Joint admin can view bookings" on public.bookings;
create policy "Only Clean Fix Joint admin can view bookings"
on public.bookings for select to authenticated
using ((auth.jwt() ->> 'email') = 'REPLACE_WITH_ADMIN_EMAIL');

drop policy if exists "Only Clean Fix Joint admin can update bookings" on public.bookings;
create policy "Only Clean Fix Joint admin can update bookings"
on public.bookings for update to authenticated
using ((auth.jwt() ->> 'email') = 'REPLACE_WITH_ADMIN_EMAIL')
with check ((auth.jwt() ->> 'email') = 'REPLACE_WITH_ADMIN_EMAIL');
