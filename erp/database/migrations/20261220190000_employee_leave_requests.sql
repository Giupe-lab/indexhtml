-- ORVEX HR: employee leave request workflow.
-- Requests are submitted through SECURITY DEFINER RPCs so employees cannot
-- spoof employee IDs, organizations, approval state or reviewer identity.

create table if not exists public.employee_leave_requests (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  employee_id uuid not null,
  employee_name text not null,
  leave_type text not null check (leave_type in ('annual','sick','parental','unpaid','other')),
  start_date date not null,
  end_date date not null,
  reason text,
  status text not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  requested_by uuid not null,
  decided_by uuid,
  decision_note text,
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint employee_leave_employee_same_org_fk foreign key (organization_id, employee_id) references public.employees(organization_id, id) on delete restrict,
  constraint employee_leave_dates_valid check (end_date >= start_date),
  constraint employee_leave_reason_length check (reason is null or char_length(reason) <= 1000),
  constraint employee_leave_decision_note_length check (decision_note is null or char_length(decision_note) <= 500)
);

create index if not exists employee_leave_org_created_idx
  on public.employee_leave_requests (organization_id, created_at desc);
create index if not exists employee_leave_org_status_dates_idx
  on public.employee_leave_requests (organization_id, status, start_date, end_date);
create index if not exists employee_leave_employee_dates_idx
  on public.employee_leave_requests (employee_id, start_date desc);

alter table public.employee_leave_requests enable row level security;

revoke all on table public.employee_leave_requests from anon, public;
grant select on table public.employee_leave_requests to authenticated;

drop policy if exists employee_leave_select on public.employee_leave_requests;
create policy employee_leave_select
on public.employee_leave_requests
for select
to authenticated
using (
  private.has_org_role(organization_id, array['owner','admin','manager','hr']::text[])
  or (
    requested_by = (select auth.uid())
    and private.has_org_role(organization_id, null::text[])
  )
);

create or replace function public.submit_employee_leave_request(
  p_leave_type text,
  p_start_date date,
  p_end_date date,
  p_reason text default null
)
returns uuid
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_user_id uuid := auth.uid();
  v_employee public.employees%rowtype;
  v_request_id uuid;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if p_leave_type is null or p_leave_type not in ('annual','sick','parental','unpaid','other') then
    raise exception 'Invalid leave type' using errcode = '22023';
  end if;
  if p_start_date is null or p_end_date is null or p_end_date < p_start_date then
    raise exception 'Invalid leave date range' using errcode = '22007';
  end if;
  if p_reason is not null and char_length(p_reason) > 1000 then
    raise exception 'Reason is too long' using errcode = '22023';
  end if;

  select e.* into v_employee
  from public.employees e
  where e.auth_user_id = v_user_id
    and e.status = 'active'
    and private.has_org_role(e.organization_id, null::text[])
  order by e.created_at
  limit 1;

  if not found then
    raise exception 'No active employee profile is linked to this account. Ask an HR administrator to link your profile.' using errcode = 'P0001';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(v_employee.id::text, 0));
  if exists (
    select 1 from public.employee_leave_requests r
    where r.employee_id = v_employee.id
      and r.status in ('pending','approved')
      and r.start_date <= p_end_date
      and r.end_date >= p_start_date
  ) then
    raise exception 'This request overlaps an existing pending or approved leave request.' using errcode = '23P01';
  end if;

  insert into public.employee_leave_requests (
    organization_id, employee_id, employee_name, leave_type,
    start_date, end_date, reason, requested_by
  )
  values (
    v_employee.organization_id,
    v_employee.id,
    concat_ws(' ', v_employee.first_name, v_employee.last_name),
    p_leave_type,
    p_start_date,
    p_end_date,
    nullif(btrim(p_reason), ''),
    v_user_id
  )
  returning id into v_request_id;

  insert into public.audit_logs (
    organization_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  values (
    v_employee.organization_id, v_user_id, 'create',
    'employee_leave_request', v_request_id,
    jsonb_build_object('leave_type',p_leave_type,'start_date',p_start_date,'end_date',p_end_date,'status','pending')
  );

  insert into public.notifications (organization_id, user_id, title, body, category)
  select v_employee.organization_id, m.user_id,
         'Nuova richiesta ferie/permesso',
         concat_ws(' ', concat_ws(' ', v_employee.first_name, v_employee.last_name),
                   'ha inviato una richiesta dal', p_start_date, 'al', p_end_date, '.'),
         'workflow'
  from public.organization_members m
  where m.organization_id = v_employee.organization_id
    and m.role in ('owner','admin','manager','hr')
    and m.user_id <> v_user_id;

  return v_request_id;
end;
$$;

create or replace function public.review_employee_leave_request(
  p_request_id uuid,
  p_decision text,
  p_note text default null
)
returns text
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_request public.employee_leave_requests%rowtype;
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if p_decision is null or p_decision not in ('approved','rejected') then
    raise exception 'Decision must be approved or rejected' using errcode = '22023';
  end if;
  if p_note is not null and char_length(p_note) > 500 then
    raise exception 'Decision note is too long' using errcode = '22023';
  end if;

  select r.* into v_request
  from public.employee_leave_requests r
  where r.id = p_request_id
  for update;

  if not found then
    raise exception 'Leave request not found' using errcode = 'P0002';
  end if;
  if not private.has_org_role(v_request.organization_id, array['owner','admin','manager','hr']::text[]) then
    raise exception 'Not authorized to review this request' using errcode = '42501';
  end if;
  if v_request.status <> 'pending' then
    raise exception 'Only pending requests can be reviewed' using errcode = '55000';
  end if;

  update public.employee_leave_requests
  set status = p_decision,
      decided_by = v_user_id,
      decided_at = now(),
      decision_note = nullif(btrim(p_note), ''),
      updated_at = now()
  where id = p_request_id;

  insert into public.audit_logs (
    organization_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  values (
    v_request.organization_id, v_user_id, p_decision,
    'employee_leave_request', p_request_id,
    jsonb_build_object('status',v_request.status),
    jsonb_build_object('status',p_decision,'decision_note',nullif(btrim(p_note),''),'decided_at',now())
  );

  insert into public.notifications (organization_id, user_id, title, body, category)
  values (
    v_request.organization_id, v_request.requested_by,
    case when p_decision='approved' then 'Richiesta approvata' else 'Richiesta respinta' end,
    concat('La tua richiesta dal ',v_request.start_date,' al ',v_request.end_date,' è stata ',case when p_decision='approved' then 'approvata.' else 'respinta.' end),
    'workflow'
  );

  return p_decision;
end;
$$;

create or replace function public.cancel_employee_leave_request(p_request_id uuid)
returns text
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_request public.employee_leave_requests%rowtype;
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  select r.* into v_request
  from public.employee_leave_requests r
  where r.id = p_request_id
  for update;

  if not found then
    raise exception 'Leave request not found' using errcode = 'P0002';
  end if;
  if v_request.requested_by <> v_user_id
     or not private.has_org_role(v_request.organization_id, null::text[]) then
    raise exception 'Not authorized to cancel this request' using errcode = '42501';
  end if;
  if v_request.status <> 'pending' then
    raise exception 'Only pending requests can be cancelled' using errcode = '55000';
  end if;

  update public.employee_leave_requests
  set status='cancelled', updated_at=now()
  where id=p_request_id;

  insert into public.audit_logs (
    organization_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  values (
    v_request.organization_id, v_user_id, 'cancel',
    'employee_leave_request', p_request_id,
    jsonb_build_object('status',v_request.status),
    jsonb_build_object('status','cancelled')
  );

  return 'cancelled';
end;
$$;

create or replace function public.link_employee_account(
  p_employee_id uuid,
  p_email text
)
returns uuid
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_employee public.employees%rowtype;
  v_target_user uuid;
  v_member_count integer;
  v_actor uuid := auth.uid();
begin
  if v_actor is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if nullif(btrim(p_email),'') is null then
    raise exception 'A member email is required' using errcode = '22023';
  end if;

  select e.* into v_employee
  from public.employees e
  where e.id = p_employee_id
  for update;

  if not found then
    raise exception 'Employee profile not found' using errcode = 'P0002';
  end if;
  if not private.has_org_role(v_employee.organization_id, array['owner','admin','hr']::text[]) then
    raise exception 'Only owner, admin or HR can link an employee account' using errcode = '42501';
  end if;

  select count(*)::integer, min(m.user_id::text)::uuid
  into v_member_count, v_target_user
  from public.organization_members m
  join auth.users u on u.id = m.user_id
  where m.organization_id = v_employee.organization_id
    and lower(u.email) = lower(btrim(p_email));

  if v_member_count = 0 then
    raise exception 'No workspace member has this email. Invite the person first, then link the employee profile.' using errcode = 'P0002';
  end if;
  if v_member_count <> 1 then
    raise exception 'More than one workspace member matches this email. Resolve duplicate member records before linking.' using errcode = '21000';
  end if;
  if v_employee.auth_user_id is not null and v_employee.auth_user_id <> v_target_user then
    raise exception 'This employee profile is already linked to another account. Ask an administrator to review it.' using errcode = '23505';
  end if;
  if exists (
    select 1 from public.employees e
    where e.organization_id = v_employee.organization_id
      and e.auth_user_id = v_target_user
      and e.id <> v_employee.id
  ) then
    raise exception 'This account is already linked to another employee profile in this workspace.' using errcode = '23505';
  end if;

  update public.employees
  set auth_user_id = v_target_user, updated_at = now()
  where id = p_employee_id;

  insert into public.audit_logs (
    organization_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  values (
    v_employee.organization_id, v_actor, 'link_account',
    'employee', p_employee_id,
    jsonb_build_object('auth_user_id',v_employee.auth_user_id),
    jsonb_build_object('auth_user_id',v_target_user,'member_email',lower(btrim(p_email)))
  );

  return v_target_user;
end;
$$;

revoke all on function public.submit_employee_leave_request(text,date,date,text) from public, anon;
revoke all on function public.review_employee_leave_request(uuid,text,text) from public, anon;
revoke all on function public.cancel_employee_leave_request(uuid) from public, anon;
revoke all on function public.link_employee_account(uuid,text) from public, anon;
grant execute on function public.submit_employee_leave_request(text,date,date,text) to authenticated;
grant execute on function public.review_employee_leave_request(uuid,text,text) to authenticated;
grant execute on function public.cancel_employee_leave_request(uuid) to authenticated;
grant execute on function public.link_employee_account(uuid,text) to authenticated;

comment on table public.employee_leave_requests is
  'Tenant-scoped employee leave requests. Submission, review and cancellation are restricted to authenticated RPC workflows.';
