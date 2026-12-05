-- Clean Fix Joint account profiles and safe role assignment.
-- Run this file in Supabase SQL Editor.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  role text not null default 'customer'
    check (role in ('customer', 'owner_pending', 'owner', 'admin')),
  approval_status text not null default 'approved'
    check (approval_status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
revoke all on public.profiles from anon, public;
grant select on public.profiles to authenticated;

drop policy if exists "Users can read their own profile" on public.profiles;
create policy "Users can read their own profile"
on public.profiles for select to authenticated
using (auth.uid() = id);

drop policy if exists "Clean Fix Joint admin can read all profiles" on public.profiles;
create policy "Clean Fix Joint admin can read all profiles"
on public.profiles for select to authenticated
using (lower(coalesce(auth.jwt() ->> 'email', '')) = 'obarekingpin@gmail.com');

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_role text;
  assigned_role text;
  assigned_approval text;
begin
  requested_role := coalesce(new.raw_user_meta_data ->> 'requested_role', 'customer');

  if lower(coalesce(new.email, '')) = 'obarekingpin@gmail.com' then
    assigned_role := 'admin';
    assigned_approval := 'approved';
  elsif requested_role = 'owner' then
    assigned_role := 'owner_pending';
    assigned_approval := 'pending';
  else
    assigned_role := 'customer';
    assigned_approval := 'approved';
  end if;

  insert into public.profiles (id, full_name, role, approval_status)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'full_name', ''), 80),
    assigned_role,
    assigned_approval
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_clean_fix_joint on auth.users;
create trigger on_auth_user_created_clean_fix_joint
after insert on auth.users
for each row execute procedure public.handle_new_user();


-- Backfill profiles for accounts that already existed before this trigger was installed.
insert into public.profiles (id, full_name, role, approval_status)
select
  u.id,
  left(coalesce(u.raw_user_meta_data ->> 'full_name', ''), 80),
  case
    when lower(coalesce(u.email, '')) = 'obarekingpin@gmail.com' then 'admin'
    when u.raw_user_meta_data ->> 'requested_role' = 'owner' then 'owner_pending'
    else 'customer'
  end,
  case
    when lower(coalesce(u.email, '')) = 'obarekingpin@gmail.com' then 'approved'
    when u.raw_user_meta_data ->> 'requested_role' = 'owner' then 'pending'
    else 'approved'
  end
from auth.users u
on conflict (id) do nothing;

-- Admin approval for a barbershop owner can be performed in the Supabase SQL Editor:
-- update public.profiles
-- set role = 'owner', approval_status = 'approved', updated_at = now()
-- where id = 'THE_USER_UUID' and role = 'owner_pending';
