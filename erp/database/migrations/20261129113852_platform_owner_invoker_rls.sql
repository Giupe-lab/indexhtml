-- Make the owner lookup SECURITY INVOKER and grant only self-row visibility.
alter table private.platform_owners enable row level security;
revoke all on private.platform_owners from public, anon, authenticated;
grant usage on schema private to authenticated;
grant select on private.platform_owners to authenticated;
drop policy if exists platform_owner_self_read on private.platform_owners;
create policy platform_owner_self_read
on private.platform_owners
for select
to authenticated
using (user_id = (select auth.uid()));

create or replace function public.is_platform_owner()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1
    from private.platform_owners po
    where po.user_id = (select auth.uid())
  );
$$;
revoke all on function public.is_platform_owner() from public, anon, authenticated;
grant execute on function public.is_platform_owner() to authenticated;
