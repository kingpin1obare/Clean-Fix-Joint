-- Let approved shop owners and admins manage customer service statuses from the website dashboard.
-- Run after 20261205000400_customer_service_history.sql.
drop policy if exists "Admin can manage customer services" on public.customer_services;
drop policy if exists "Shop staff can manage customer services" on public.customer_services;
create policy "Shop staff can manage customer services"
on public.customer_services
for all
to authenticated
using (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.role in ('admin', 'owner')
      and p.approval_status = 'approved'
  )
)
with check (
  exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.role in ('admin', 'owner')
      and p.approval_status = 'approved'
  )
);
