-- Customer reviews for Clean Fix Joint.
-- Run this migration in the Supabase SQL Editor.
create table if not exists public.service_reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  customer_name text not null default '',
  service text not null check (char_length(service) between 2 and 100),
  rating integer not null check (rating between 1 and 5),
  comment text not null check (char_length(trim(comment)) between 5 and 1000),
  created_at timestamptz not null default now()
);

alter table public.service_reviews enable row level security;
revoke all on public.service_reviews from public;
grant select on public.service_reviews to anon, authenticated;
grant insert on public.service_reviews to authenticated;

drop policy if exists "Anyone can read customer reviews" on public.service_reviews;
create policy "Anyone can read customer reviews"
on public.service_reviews for select
to anon, authenticated
using (true);

drop policy if exists "Customers can submit their own reviews" on public.service_reviews;
create policy "Customers can submit their own reviews"
on public.service_reviews for insert
to authenticated
with check (
  auth.uid() = user_id
  and exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'customer'
  )
);

create or replace function public.set_service_review_customer_name()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  select left(coalesce(nullif(trim(p.full_name), ''), 'Customer'), 80)
  into new.customer_name
  from public.profiles p
  where p.id = new.user_id;

  if new.customer_name is null or trim(new.customer_name) = '' then
    new.customer_name := 'Customer';
  end if;

  return new;
end;
$$;

drop trigger if exists set_service_review_customer_name on public.service_reviews;
create trigger set_service_review_customer_name
before insert on public.service_reviews
for each row execute procedure public.set_service_review_customer_name();

create index if not exists service_reviews_created_at_idx
on public.service_reviews (created_at desc);
