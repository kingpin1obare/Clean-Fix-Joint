-- Public, read-only directory of approved shop owners who have active services.
-- Exposes only the owner's profile ID and display name, never email or private profile fields.

create or replace view public.public_shop_owners
with (security_barrier = true)
as
select p.id, p.full_name
from public.profiles p
where p.role = 'owner'
  and p.approval_status = 'approved'
  and exists (
    select 1
    from public.shop_services s
    where s.owner_id = p.id
      and s.active = true
  );

grant select on public.public_shop_owners to anon, authenticated;
