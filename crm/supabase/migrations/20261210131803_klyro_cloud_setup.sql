-- KLYRO CRM cloud setup
-- Run once in a new Supabase project owned by the buyer.
-- Browser clients use only the publishable key. All tenant access is enforced by RLS.

create table public.klyro_workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 2 and 120),
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table public.klyro_memberships (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.klyro_workspaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'owner' check (role = 'owner'),
  created_at timestamptz not null default now(),
  unique (user_id)
);

create table public.klyro_contacts (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.klyro_workspaces(id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 1 and 160),
  company text,
  email text,
  phone text,
  status text not null default 'Lead'
    check (status in ('Lead','Qualified','Proposal','Won','Lost')),
  deal_value numeric(14,2) not null default 0 check (deal_value >= 0),
  notes text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, workspace_id)
);

create table public.klyro_tasks (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.klyro_workspaces(id) on delete cascade,
  contact_id uuid,
  title text not null check (char_length(btrim(title)) between 1 and 240),
  due_date date,
  done boolean not null default false,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint klyro_tasks_contact_same_workspace_fk
    foreign key (contact_id, workspace_id)
    references public.klyro_contacts(id, workspace_id)
    on delete set null (contact_id)
);

create table public.klyro_activities (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.klyro_workspaces(id) on delete cascade,
  contact_id uuid,
  title text not null check (char_length(btrim(title)) between 1 and 180),
  detail text not null default '',
  icon text not null default '•',
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  constraint klyro_activities_contact_same_workspace_fk
    foreign key (contact_id, workspace_id)
    references public.klyro_contacts(id, workspace_id)
    on delete set null (contact_id)
);

create index klyro_memberships_user_idx on public.klyro_memberships(user_id);
create index klyro_contacts_workspace_updated_idx on public.klyro_contacts(workspace_id, updated_at desc);
create index klyro_contacts_workspace_status_idx on public.klyro_contacts(workspace_id, status);
create index klyro_tasks_workspace_due_idx on public.klyro_tasks(workspace_id, due_date);
create index klyro_activities_workspace_created_idx on public.klyro_activities(workspace_id, created_at desc);

alter table public.klyro_workspaces enable row level security;
alter table public.klyro_memberships enable row level security;
alter table public.klyro_contacts enable row level security;
alter table public.klyro_tasks enable row level security;
alter table public.klyro_activities enable row level security;

create policy klyro_workspaces_select_own
on public.klyro_workspaces for select to authenticated
using (
  created_by = (select auth.uid())
  or exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_workspaces.id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_workspaces_insert_own
on public.klyro_workspaces for insert to authenticated
with check (created_by = (select auth.uid()));

create policy klyro_workspaces_update_owner
on public.klyro_workspaces for update to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_workspaces.id
      and m.user_id = (select auth.uid())
      and m.role = 'owner'
  )
)
with check (created_by = (select auth.uid()));

create policy klyro_workspaces_delete_owner
on public.klyro_workspaces for delete to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_workspaces.id
      and m.user_id = (select auth.uid())
      and m.role = 'owner'
  )
);

create policy klyro_memberships_select_self
on public.klyro_memberships for select to authenticated
using (user_id = (select auth.uid()));

create policy klyro_memberships_insert_first_owner
on public.klyro_memberships for insert to authenticated
with check (
  user_id = (select auth.uid())
  and role = 'owner'
  and exists (
    select 1 from public.klyro_workspaces w
    where w.id = klyro_memberships.workspace_id
      and w.created_by = (select auth.uid())
  )
);

create policy klyro_contacts_select_member
on public.klyro_contacts for select to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_contacts.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_contacts_insert_member
on public.klyro_contacts for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_contacts.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_contacts_update_member
on public.klyro_contacts for update to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_contacts.workspace_id
      and m.user_id = (select auth.uid())
  )
)
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_contacts.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_contacts_delete_member
on public.klyro_contacts for delete to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_contacts.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_tasks_select_member
on public.klyro_tasks for select to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_tasks.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_tasks_insert_member
on public.klyro_tasks for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_tasks.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_tasks_update_member
on public.klyro_tasks for update to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_tasks.workspace_id
      and m.user_id = (select auth.uid())
  )
)
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_tasks.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_tasks_delete_member
on public.klyro_tasks for delete to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_tasks.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_activities_select_member
on public.klyro_activities for select to authenticated
using (
  exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_activities.workspace_id
      and m.user_id = (select auth.uid())
  )
);

create policy klyro_activities_insert_member
on public.klyro_activities for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.klyro_memberships m
    where m.workspace_id = klyro_activities.workspace_id
      and m.user_id = (select auth.uid())
  )
);

grant usage on schema public to authenticated;
grant select, insert, update, delete on public.klyro_workspaces to authenticated;
grant select, insert on public.klyro_memberships to authenticated;
grant select, insert, update, delete on public.klyro_contacts to authenticated;
grant select, insert, update, delete on public.klyro_tasks to authenticated;
grant select, insert on public.klyro_activities to authenticated;
revoke all on public.klyro_workspaces, public.klyro_memberships,
  public.klyro_contacts, public.klyro_tasks, public.klyro_activities from anon;

create or replace function public.klyro_create_workspace(p_name text)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_workspace_id uuid;
  v_name text := nullif(btrim(p_name), '');
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;
  if v_name is null or char_length(v_name) < 2 or char_length(v_name) > 120 then
    raise exception 'Workspace name must contain 2 to 120 characters';
  end if;
  if exists (
    select 1 from public.klyro_memberships m
    where m.user_id = v_user_id
  ) then
    raise exception 'This account already has a KLYRO workspace';
  end if;

  insert into public.klyro_workspaces(name, created_by)
  values (v_name, v_user_id)
  returning id into v_workspace_id;

  insert into public.klyro_memberships(workspace_id, user_id, role)
  values (v_workspace_id, v_user_id, 'owner');

  return v_workspace_id;
end;
$$;

revoke all on function public.klyro_create_workspace(text) from public, anon;
grant execute on function public.klyro_create_workspace(text) to authenticated;
