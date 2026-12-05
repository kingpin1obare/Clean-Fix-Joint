-- Allow barbershop owners to register and log in without Admin approval.
-- Existing pending or rejected owner applications are activated as owners.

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

update public.profiles
set role = 'owner',
    approval_status = 'approved'
where role = 'owner_pending';
