-- Allow users who choose Barbershop Owner during registration to use the owner role immediately.
-- Admin accounts remain restricted to the configured admin email.
-- Run this migration in Supabase SQL Editor after migrations 0002-0005.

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
    assigned_role := 'owner';
    assigned_approval := 'approved';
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

-- Also activate owner accounts that were waiting for approval before this change.
update public.profiles
set role = 'owner',
    approval_status = 'approved',
    updated_at = now()
where role = 'owner_pending';
