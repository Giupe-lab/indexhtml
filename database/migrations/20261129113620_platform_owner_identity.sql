-- ORVEX global Platform Owner identity (separate from tenant/workspace roles).
create table if not exists private.platform_owners (
  user_id uuid primary key references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  granted_by text not null default 'initial_owner_seed'
);

alter table private.platform_owners enable row level security;
revoke all on private.platform_owners from public, anon, authenticated;

insert into private.platform_owners (user_id)
values ('REPLACE_WITH_YOUR_AUTH_USER_UUID'::uuid)
on conflict (user_id) do nothing;

create or replace function public.is_platform_owner()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from private.platform_owners po
    where po.user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_platform_owner() from public, anon;
grant execute on function public.is_platform_owner() to authenticated;
