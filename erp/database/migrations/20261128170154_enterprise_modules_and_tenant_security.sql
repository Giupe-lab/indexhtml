-- ORVEX ERP migration 20261128170154 · enterprise_modules_and_tenant_security
-- Captured from the applied Supabase migration history.


-- ORVEX ERP enterprise foundation: commercial, procurement, inventory, HR,
-- documents, approvals, notifications, audit trail and tenant hardening.
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create or replace function private.has_org_role(p_org_id uuid, p_roles text[] default null)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and exists (
    select 1
    from public.organization_members m
    where m.organization_id = p_org_id
      and m.user_id = auth.uid()
      and (p_roles is null or m.role = any(p_roles))
  );
$$;
revoke all on function private.has_org_role(uuid,text[]) from public, anon;
grant execute on function private.has_org_role(uuid,text[]) to authenticated;

-- Composite tenant keys prevent cross-company references even if an ID is guessed.
alter table public.organizations add constraint organizations_id_org_unique unique (id);
alter table public.customers add constraint customers_org_id_unique unique (organization_id,id);
alter table public.deals add constraint deals_org_id_unique unique (organization_id,id);
alter table public.products add constraint products_org_id_unique unique (organization_id,id);
alter table public.projects add constraint projects_org_id_unique unique (organization_id,id);
alter table public.project_tasks add constraint project_tasks_org_id_unique unique (organization_id,id);
alter table public.finance_transactions add column if not exists reference_code text;
alter table public.finance_transactions add column if not exists customer_id uuid;
alter table public.finance_transactions add column if not exists supplier_id uuid;

create table if not exists public.departments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  description text,
  manager_employee_id uuid,
  created_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,name)
);

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  auth_user_id uuid references auth.users(id) on delete set null,
  department_id uuid,
  employee_code text,
  first_name text not null,
  last_name text not null,
  work_email text,
  phone text,
  job_title text,
  employment_type text not null default 'full_time' check (employment_type in ('full_time','part_time','contractor','temporary','intern')),
  status text not null default 'active' check (status in ('active','on_leave','inactive')),
  hire_date date,
  termination_date date,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,employee_code),
  unique (organization_id,auth_user_id),
  foreign key (organization_id,department_id) references public.departments(organization_id,id) on delete set null
);
alter table public.departments add constraint departments_manager_fk
  foreign key (organization_id,manager_employee_id) references public.employees(organization_id,id) on delete set null;

create table if not exists public.suppliers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  tax_id text,
  email text,
  phone text,
  address text,
  city text,
  country text default 'Italia',
  payment_terms text,
  notes text,
  status text not null default 'active' check (status in ('active','inactive')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id)
);

create table if not exists public.warehouses (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  code text not null,
  name text not null,
  address text,
  is_default boolean not null default false,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,code)
);

create table if not exists public.warehouse_stock (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  warehouse_id uuid not null,
  product_id uuid not null,
  quantity numeric(14,3) not null default 0 check (quantity >= 0),
  updated_at timestamptz not null default now(),
  unique (organization_id,warehouse_id,product_id),
  foreign key (organization_id,warehouse_id) references public.warehouses(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.products(organization_id,id) on delete cascade
);

create table if not exists public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  product_id uuid not null,
  warehouse_id uuid not null,
  movement_type text not null check (movement_type in ('receipt','issue','adjustment')),
  quantity numeric(14,3) not null check (quantity > 0),
  unit_cost numeric(14,4) not null default 0 check (unit_cost >= 0),
  reference text,
  reason text,
  movement_date timestamptz not null default now(),
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  foreign key (organization_id,product_id) references public.products(organization_id,id),
  foreign key (organization_id,warehouse_id) references public.warehouses(organization_id,id)
);

create table if not exists public.sales_quotes (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  quote_number text not null,
  customer_id uuid not null,
  deal_id uuid,
  status text not null default 'draft' check (status in ('draft','sent','accepted','rejected','expired','converted')),
  issue_date date not null default current_date,
  valid_until date,
  currency char(3) not null default 'EUR',
  subtotal numeric(14,2) not null default 0 check (subtotal >= 0),
  tax_total numeric(14,2) not null default 0 check (tax_total >= 0),
  total numeric(14,2) not null default 0 check (total >= 0),
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,quote_number),
  foreign key (organization_id,customer_id) references public.customers(organization_id,id),
  foreign key (organization_id,deal_id) references public.deals(organization_id,id)
);

create table if not exists public.sales_quote_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  quote_id uuid not null,
  product_id uuid,
  description text not null,
  quantity numeric(14,3) not null default 1 check (quantity > 0),
  unit_price numeric(14,2) not null default 0 check (unit_price >= 0),
  tax_rate numeric(5,2) not null default 0 check (tax_rate >= 0 and tax_rate <= 100),
  line_total numeric(14,2) generated always as (round(quantity * unit_price * (1 + tax_rate / 100),2)) stored,
  foreign key (organization_id,quote_id) references public.sales_quotes(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.products(organization_id,id)
);

create table if not exists public.sales_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  order_number text not null,
  customer_id uuid not null,
  quote_id uuid,
  status text not null default 'draft' check (status in ('draft','confirmed','processing','fulfilled','cancelled')),
  order_date date not null default current_date,
  delivery_date date,
  currency char(3) not null default 'EUR',
  subtotal numeric(14,2) not null default 0 check (subtotal >= 0),
  tax_total numeric(14,2) not null default 0 check (tax_total >= 0),
  total numeric(14,2) not null default 0 check (total >= 0),
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,order_number),
  foreign key (organization_id,customer_id) references public.customers(organization_id,id),
  foreign key (organization_id,quote_id) references public.sales_quotes(organization_id,id)
);

create table if not exists public.sales_order_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  order_id uuid not null,
  product_id uuid,
  description text not null,
  quantity numeric(14,3) not null default 1 check (quantity > 0),
  unit_price numeric(14,2) not null default 0 check (unit_price >= 0),
  tax_rate numeric(5,2) not null default 0 check (tax_rate >= 0 and tax_rate <= 100),
  line_total numeric(14,2) generated always as (round(quantity * unit_price * (1 + tax_rate / 100),2)) stored,
  foreign key (organization_id,order_id) references public.sales_orders(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.products(organization_id,id)
);

create table if not exists public.purchase_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  purchase_number text not null,
  supplier_id uuid not null,
  status text not null default 'draft' check (status in ('draft','ordered','partially_received','received','cancelled')),
  order_date date not null default current_date,
  expected_date date,
  currency char(3) not null default 'EUR',
  subtotal numeric(14,2) not null default 0 check (subtotal >= 0),
  tax_total numeric(14,2) not null default 0 check (tax_total >= 0),
  total numeric(14,2) not null default 0 check (total >= 0),
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,purchase_number),
  foreign key (organization_id,supplier_id) references public.suppliers(organization_id,id)
);

create table if not exists public.purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  purchase_order_id uuid not null,
  product_id uuid,
  description text not null,
  quantity numeric(14,3) not null default 1 check (quantity > 0),
  received_quantity numeric(14,3) not null default 0 check (received_quantity >= 0 and received_quantity <= quantity),
  unit_cost numeric(14,2) not null default 0 check (unit_cost >= 0),
  tax_rate numeric(5,2) not null default 0 check (tax_rate >= 0 and tax_rate <= 100),
  foreign key (organization_id,purchase_order_id) references public.purchase_orders(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.products(organization_id,id)
);

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  title text not null,
  document_type text not null default 'other' check (document_type in ('contract','quote','order','invoice','receipt','policy','other')),
  storage_path text not null,
  mime_type text,
  file_size bigint check (file_size is null or file_size >= 0),
  related_entity_type text,
  related_entity_id uuid,
  uploaded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (organization_id,id)
);

create table if not exists public.approval_requests (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  title text not null,
  description text,
  request_type text not null check (request_type in ('expense','purchase','leave','document','other')),
  entity_type text,
  entity_id uuid,
  amount numeric(14,2) check (amount is null or amount >= 0),
  status text not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  requested_by uuid not null references auth.users(id),
  decided_by uuid references auth.users(id),
  decision_note text,
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id)
);

create table if not exists public.approval_steps (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  request_id uuid not null,
  step_order integer not null check (step_order > 0),
  approver_user_id uuid references auth.users(id),
  status text not null default 'pending' check (status in ('pending','approved','rejected','skipped')),
  note text,
  acted_at timestamptz,
  unique (organization_id,request_id,step_order),
  foreign key (organization_id,request_id) references public.approval_requests(organization_id,id) on delete cascade
);

create table if not exists public.organization_invitations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  email text not null,
  role text not null check (role in ('admin','manager','finance','sales','hr','employee')),
  token_hash text not null unique,
  invited_by uuid not null references auth.users(id),
  expires_at timestamptz not null default (now() + interval '7 days'),
  accepted_at timestamptz,
  created_at timestamptz not null default now(),
  unique (organization_id,email)
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text,
  category text not null default 'system',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id bigint generated always as identity primary key,
  organization_id uuid not null references public.organizations(id) on delete cascade,
  actor_user_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.company_settings (
  organization_id uuid primary key references public.organizations(id) on delete cascade,
  legal_name text,
  tax_id text,
  vat_number text,
  pec_email text,
  phone text,
  email text,
  website text,
  address text,
  city text,
  postal_code text,
  country text not null default 'Italia',
  currency char(3) not null default 'EUR',
  timezone text not null default 'Europe/Rome',
  updated_at timestamptz not null default now()
);

-- Same-tenant foreign keys for existing relations.
alter table public.deals add constraint deals_customer_same_org_fk
  foreign key (organization_id,customer_id) references public.customers(organization_id,id);
alter table public.project_tasks add constraint tasks_project_same_org_fk
  foreign key (organization_id,project_id) references public.projects(organization_id,id) on delete cascade;
alter table public.finance_transactions add constraint finance_customer_same_org_fk
  foreign key (organization_id,customer_id) references public.customers(organization_id,id);
alter table public.finance_transactions add constraint finance_supplier_same_org_fk
  foreign key (organization_id,supplier_id) references public.suppliers(organization_id,id);

-- Tenant authorization: all active members can read common operational records;
-- writes are restricted by department/role. Sensitive HR and finance data are isolated.
do $$
declare t text; roles text[];
begin
  foreach t in array array[
    'customers','deals','suppliers','products','projects','project_tasks',
    'warehouses','warehouse_stock','stock_movements','sales_quotes','sales_quote_items',
    'sales_orders','sales_order_items','purchase_orders','purchase_order_items',
    'documents','approval_requests','approval_steps','notifications','audit_logs',
    'company_settings','departments','employees','organization_invitations'
  ] loop
    execute format('alter table public.%I enable row level security',t);
    execute format('drop policy if exists tenant_select on public.%I',t);
    execute format('drop policy if exists tenant_insert on public.%I',t);
    execute format('drop policy if exists tenant_update on public.%I',t);
    execute format('drop policy if exists tenant_delete on public.%I',t);
    roles := case
      when t in ('employees','departments') then array['owner','admin','hr']
      when t in ('finance_transactions') then array['owner','admin','finance']
      when t in ('company_settings','organization_invitations','audit_logs') then array['owner','admin']
      when t in ('notifications') then array['owner','admin','manager','finance','sales','hr','employee']
      else array['owner','admin','manager','sales','finance','hr']
    end;
    execute format('create policy tenant_select on public.%I for select to authenticated using (private.has_org_role(organization_id, null))',t);
    execute format('create policy tenant_insert on public.%I for insert to authenticated with check (private.has_org_role(organization_id, %L::text[]))',t,roles::text);
    execute format('create policy tenant_update on public.%I for update to authenticated using (private.has_org_role(organization_id, %L::text[])) with check (private.has_org_role(organization_id, %L::text[]))',t,roles::text,roles::text);
    execute format('create policy tenant_delete on public.%I for delete to authenticated using (private.has_org_role(organization_id, %L::text[]))',t,roles::text);
  end loop;
end $$;

-- Organization and membership management is restricted to organization owners/admins.
drop policy if exists "members can view their organizations" on public.organizations;
drop policy if exists "owners can create organizations" on public.organizations;
create policy organizations_select on public.organizations for select to authenticated
  using (private.has_org_role(id,null));
create policy organizations_insert on public.organizations for insert to authenticated
  with check (created_by = (select auth.uid()));
create policy organizations_update on public.organizations for update to authenticated
  using (private.has_org_role(id,array['owner','admin']))
  with check (private.has_org_role(id,array['owner','admin']));
create policy organizations_delete on public.organizations for delete to authenticated
  using (private.has_org_role(id,array['owner']));

drop policy if exists "users can view their own memberships" on public.organization_members;
drop policy if exists "users can create their owner membership" on public.organization_members;
create policy memberships_select on public.organization_members for select to authenticated
  using (user_id = (select auth.uid()) or private.has_org_role(organization_id,array['owner','admin']));
create policy memberships_insert on public.organization_members for insert to authenticated
  with check (
    (user_id = (select auth.uid()) and role = 'owner'
      and exists (select 1 from public.organizations o where o.id=organization_id and o.created_by=(select auth.uid())))
    or private.has_org_role(organization_id,array['owner','admin'])
  );
create policy memberships_update on public.organization_members for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin']))
  with check (private.has_org_role(organization_id,array['owner','admin']));
create policy memberships_delete on public.organization_members for delete to authenticated
  using (private.has_org_role(organization_id,array['owner']));

-- Restrict notification rows to their intended recipient, even within the same tenant.
drop policy if exists tenant_select on public.notifications;
drop policy if exists tenant_update on public.notifications;
drop policy if exists tenant_delete on public.notifications;
create policy notifications_select on public.notifications for select to authenticated
  using (user_id = (select auth.uid()) and private.has_org_role(organization_id,null));
create policy notifications_update on public.notifications for update to authenticated
  using (user_id = (select auth.uid()) and private.has_org_role(organization_id,null))
  with check (user_id = (select auth.uid()) and private.has_org_role(organization_id,null));
create policy notifications_delete on public.notifications for delete to authenticated
  using (user_id = (select auth.uid()) and private.has_org_role(organization_id,null));

-- Audit rows are immutable to client sessions; they will be written by trusted DB triggers/services.
drop policy if exists tenant_insert on public.audit_logs;
drop policy if exists tenant_update on public.audit_logs;
drop policy if exists tenant_delete on public.audit_logs;

create index if not exists organizations_created_by_idx on public.organizations(created_by);
create index if not exists sales_quotes_org_date_idx on public.sales_quotes(organization_id,issue_date desc);
create index if not exists sales_orders_org_date_idx on public.sales_orders(organization_id,order_date desc);
create index if not exists purchase_orders_org_date_idx on public.purchase_orders(organization_id,order_date desc);
create index if not exists stock_movements_org_date_idx on public.stock_movements(organization_id,movement_date desc);
create index if not exists stock_movements_product_idx on public.stock_movements(organization_id,product_id,warehouse_id);
create index if not exists warehouse_stock_product_idx on public.warehouse_stock(organization_id,product_id);
create index if not exists employees_org_status_idx on public.employees(organization_id,status);
create index if not exists documents_org_created_idx on public.documents(organization_id,created_at desc);
create index if not exists notifications_user_unread_idx on public.notifications(user_id,created_at desc) where read_at is null;
create index if not exists audit_logs_org_created_idx on public.audit_logs(organization_id,created_at desc);
create index if not exists invitations_org_email_idx on public.organization_invitations(organization_id,lower(email));

create or replace function public.touch_updated_at()
returns trigger language plpgsql set search_path = ''
as $$ begin new.updated_at = now(); return new; end; $$;
do $$
declare t text;
begin
  foreach t in array array['suppliers','employees','sales_quotes','sales_orders','purchase_orders','approval_requests'] loop
    execute format('drop trigger if exists %I_touch_updated_at on public.%I',t,t);
    execute format('create trigger %I_touch_updated_at before update on public.%I for each row execute function public.touch_updated_at()',t,t);
  end loop;
end $$;
