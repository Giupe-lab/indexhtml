-- ORVEX prerequisite: organization ownership is required by later RLS policies and workspace provisioning.
alter table public.organizations
  add column if not exists created_by uuid references auth.users(id) on delete set null;
