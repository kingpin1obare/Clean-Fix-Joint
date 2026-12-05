-- Require Admin verification for all NEW barbershop owner registrations.
-- Existing approved owners remain approved.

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

-- Put previously auto-approved owner accounts back into the verification queue.
update public.profiles
set role = 'owner_pending',
    approval_status = 'pending',
    updated_at = now()
where role = 'owner';

-- Admin-only list of owner applications awaiting verification.
create or replace function public.admin_list_pending_owner_requests()
returns table (
  user_id uuid,
  full_name text,
  email text,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if lower(coalesce(auth.jwt() ->> 'email', '')) <> 'obarekingpin@gmail.com' then
    raise exception 'Not authorized';
  end if;

  return query
  select p.id, p.full_name, u.email::text, p.created_at
  from public.profiles p
  join auth.users u on u.id = p.id
  where p.role = 'owner_pending'
    and p.approval_status = 'pending'
  order by p.created_at asc;
end;
$$;

-- Admin-only approval or rejection of an owner application.
create or replace function public.admin_review_owner_request(
  target_user_id uuid,
  decision text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if lower(coalesce(auth.jwt() ->> 'email', '')) <> 'obarekingpin@gmail.com' then
    raise exception 'Not authorized';
  end if;

  if decision not in ('approve', 'reject') then
    raise exception 'Decision must be approve or reject';
  end if;

  update public.profiles
  set role = case when decision = 'approve' then 'owner' else 'owner_pending' end,
      approval_status = case when decision = 'approve' then 'approved' else 'rejected' end,
      updated_at = now()
  where id = target_user_id
    and role = 'owner_pending'
    and approval_status = 'pending';

  if not found then
    raise exception 'Pending owner application not found';
  end if;
end;
$$;

revoke all on function public.admin_list_pending_owner_requests() from public, anon;
revoke all on function public.admin_review_owner_request(uuid, text) from public, anon;
grant execute on function public.admin_list_pending_owner_requests() to authenticated;
grant execute on function public.admin_review_owner_request(uuid, text) to authenticated;
