-- ORVEX ERP migration 20261128170842 · sales_invoicing_and_payment_tracking
-- Captured from the applied Supabase migration history.


create table if not exists public.sales_invoices (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  invoice_number text not null,
  customer_id uuid not null,
  sales_order_id uuid,
  status text not null default 'draft' check (status in ('draft','issued','partially_paid','paid','overdue','void')),
  issue_date date,
  due_date date,
  currency char(3) not null default 'EUR',
  subtotal numeric(14,2) not null default 0 check (subtotal>=0),
  tax_total numeric(14,2) not null default 0 check (tax_total>=0),
  total numeric(14,2) not null default 0 check (total>=0),
  amount_paid numeric(14,2) not null default 0 check (amount_paid>=0 and amount_paid<=total),
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,invoice_number),
  unique (organization_id,sales_order_id),
  foreign key (organization_id,customer_id) references public.customers(organization_id,id),
  foreign key (organization_id,sales_order_id) references public.sales_orders(organization_id,id)
);
create table if not exists public.sales_invoice_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  invoice_id uuid not null,
  product_id uuid,
  description text not null,
  quantity numeric(14,3) not null default 1 check (quantity>0),
  unit_price numeric(14,2) not null default 0 check (unit_price>=0),
  tax_rate numeric(5,2) not null default 0 check (tax_rate>=0 and tax_rate<=100),
  line_total numeric(14,2) generated always as (round(quantity*unit_price*(1+tax_rate/100),2)) stored,
  foreign key (organization_id,invoice_id) references public.sales_invoices(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.products(organization_id,id)
);
create table if not exists public.invoice_payments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  invoice_id uuid not null,
  payment_date date not null default current_date,
  amount numeric(14,2) not null check (amount>0),
  payment_method text not null default 'bank_transfer' check (payment_method in ('bank_transfer','cash','card','direct_debit','other')),
  reference text,
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  foreign key (organization_id,invoice_id) references public.sales_invoices(organization_id,id) on delete cascade
);

alter table public.sales_invoices enable row level security;
alter table public.sales_invoice_items enable row level security;
alter table public.invoice_payments enable row level security;

create policy invoices_select on public.sales_invoices for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance','sales']));
create policy invoices_insert on public.sales_invoices for insert to authenticated
  with check (private.has_org_role(organization_id,array['owner','admin','finance','sales']));
create policy invoices_update on public.sales_invoices for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance']))
  with check (private.has_org_role(organization_id,array['owner','admin','finance']));
create policy invoices_delete on public.sales_invoices for delete to authenticated
  using (private.has_org_role(organization_id,array['owner','admin']));

create policy invoice_items_select on public.sales_invoice_items for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance','sales']));
create policy invoice_items_insert on public.sales_invoice_items for insert to authenticated
  with check (private.has_org_role(organization_id,array['owner','admin','finance','sales']));
create policy invoice_items_update on public.sales_invoice_items for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance','sales']))
  with check (private.has_org_role(organization_id,array['owner','admin','finance','sales']));
create policy invoice_items_delete on public.sales_invoice_items for delete to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance','sales']));

create policy invoice_payments_select on public.invoice_payments for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance']));
create policy invoice_payments_insert on public.invoice_payments for insert to authenticated
  with check (private.has_org_role(organization_id,array['owner','admin','finance']));
create policy invoice_payments_update on public.invoice_payments for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance']))
  with check (private.has_org_role(organization_id,array['owner','admin','finance']));
create policy invoice_payments_delete on public.invoice_payments for delete to authenticated
  using (private.has_org_role(organization_id,array['owner','admin']));

create index if not exists invoices_org_date_idx on public.sales_invoices(organization_id,issue_date desc);
create index if not exists invoice_items_parent_idx on public.sales_invoice_items(organization_id,invoice_id);
create index if not exists invoice_items_product_idx on public.sales_invoice_items(organization_id,product_id);
create index if not exists invoice_payments_parent_idx on public.invoice_payments(organization_id,invoice_id,payment_date desc);
create index if not exists invoice_payments_created_by_idx on public.invoice_payments(created_by);

create or replace function private.recalculate_invoice_totals()
returns trigger language plpgsql set search_path = ''
as $$
declare v_org uuid; v_invoice uuid; v_sub numeric(14,2); v_tax numeric(14,2);
begin
  if tg_op='DELETE' then
    v_org:=(to_jsonb(old)->>'organization_id')::uuid;
    v_invoice:=(to_jsonb(old)->>'invoice_id')::uuid;
  else
    v_org:=(to_jsonb(new)->>'organization_id')::uuid;
    v_invoice:=(to_jsonb(new)->>'invoice_id')::uuid;
  end if;
  select coalesce(sum(quantity*unit_price),0),coalesce(sum(quantity*unit_price*tax_rate/100),0)
    into v_sub,v_tax from public.sales_invoice_items where organization_id=v_org and invoice_id=v_invoice;
  update public.sales_invoices set subtotal=v_sub,tax_total=v_tax,total=v_sub+v_tax
    where organization_id=v_org and id=v_invoice;
  if tg_op='DELETE' then return old; else return new; end if;
end;
$$;
revoke all on function private.recalculate_invoice_totals() from public,anon,authenticated;
create trigger invoice_items_recalculate after insert or update or delete on public.sales_invoice_items
for each row execute function private.recalculate_invoice_totals();

create or replace function public.create_invoice_from_order(p_order_id uuid)
returns uuid language plpgsql security invoker set search_path = ''
as $$
declare v_order public.sales_orders%rowtype; v_invoice uuid; v_number text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.sales_orders where id=p_order_id;
  if not found or not private.has_org_role(v_order.organization_id,array['owner','admin','finance','sales']) then
    raise exception 'Order not found or access denied';
  end if;
  if v_order.status<>'fulfilled' then raise exception 'Only fulfilled orders can be invoiced'; end if;
  if exists(select 1 from public.sales_invoices where organization_id=v_order.organization_id and sales_order_id=v_order.id) then
    raise exception 'An invoice already exists for this order';
  end if;
  if not exists(select 1 from public.sales_order_items where organization_id=v_order.organization_id and order_id=v_order.id) then
    raise exception 'Order has no detail lines';
  end if;
  v_number:='INV-'||to_char(current_date,'YYYYMMDD')||'-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));
  insert into public.sales_invoices(organization_id,invoice_number,customer_id,sales_order_id,status,issue_date,due_date,subtotal,tax_total,total,created_by)
    values(v_order.organization_id,v_number,v_order.customer_id,v_order.id,'draft',current_date,current_date+30,v_order.subtotal,v_order.tax_total,v_order.total,auth.uid())
    returning id into v_invoice;
  insert into public.sales_invoice_items(organization_id,invoice_id,product_id,description,quantity,unit_price,tax_rate)
    select organization_id,v_invoice,product_id,description,quantity,unit_price,tax_rate
    from public.sales_order_items where organization_id=v_order.organization_id and order_id=v_order.id;
  return v_invoice;
end;
$$;
revoke all on function public.create_invoice_from_order(uuid) from public,anon;
grant execute on function public.create_invoice_from_order(uuid) to authenticated;

create or replace function public.issue_sales_invoice(p_invoice_id uuid)
returns uuid language plpgsql security invoker set search_path = ''
as $$
declare v_invoice public.sales_invoices%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_invoice from public.sales_invoices where id=p_invoice_id for update;
  if not found or not private.has_org_role(v_invoice.organization_id,array['owner','admin','finance']) then
    raise exception 'Invoice not found or issue permission denied';
  end if;
  if v_invoice.status<>'draft' then raise exception 'Only draft invoices can be issued'; end if;
  if v_invoice.total<=0 then raise exception 'Invoice total must be greater than zero'; end if;
  update public.sales_invoices set status='issued',issue_date=coalesce(issue_date,current_date) where id=p_invoice_id;
  return p_invoice_id;
end;
$$;
revoke all on function public.issue_sales_invoice(uuid) from public,anon;
grant execute on function public.issue_sales_invoice(uuid) to authenticated;

create or replace function private.record_invoice_payment(
  p_invoice_id uuid,p_amount numeric,p_payment_date date,p_payment_method text,p_reference text default null
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_invoice public.sales_invoices%rowtype; v_payment uuid; v_status text; v_balance numeric(14,2);
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_invoice from public.sales_invoices where id=p_invoice_id for update;
  if not found or not private.has_org_role(v_invoice.organization_id,array['owner','admin','finance']) then
    raise exception 'Invoice not found or payment permission denied';
  end if;
  if v_invoice.status not in ('issued','partially_paid','overdue') then raise exception 'Invoice is not payable'; end if;
  if p_amount is null or p_amount<=0 then raise exception 'Payment amount must be greater than zero'; end if;
  v_balance:=v_invoice.total-v_invoice.amount_paid;
  if p_amount>v_balance then raise exception 'Payment exceeds the outstanding balance'; end if;
  if p_payment_method not in ('bank_transfer','cash','card','direct_debit','other') then raise exception 'Invalid payment method'; end if;
  insert into public.invoice_payments(organization_id,invoice_id,payment_date,amount,payment_method,reference,created_by)
    values(v_invoice.organization_id,v_invoice.id,coalesce(p_payment_date,current_date),p_amount,p_payment_method,p_reference,auth.uid())
    returning id into v_payment;
  v_status:=case when v_invoice.amount_paid+p_amount>=v_invoice.total then 'paid' else 'partially_paid' end;
  update public.sales_invoices set amount_paid=amount_paid+p_amount,status=v_status where id=v_invoice.id;
  insert into public.finance_transactions(organization_id,kind,category,description,amount,transaction_date,status,created_by,customer_id,reference_code)
    values(v_invoice.organization_id,'income','Incasso fattura','Incasso fattura '||v_invoice.invoice_number,p_amount,coalesce(p_payment_date,current_date),'posted',auth.uid(),v_invoice.customer_id,v_invoice.invoice_number);
  return v_payment;
end;
$$;
revoke all on function private.record_invoice_payment(uuid,numeric,date,text,text) from public,anon;
grant execute on function private.record_invoice_payment(uuid,numeric,date,text,text) to authenticated;
create or replace function public.record_invoice_payment(
  p_invoice_id uuid,p_amount numeric,p_payment_date date,p_payment_method text,p_reference text default null
)
returns uuid language sql security invoker set search_path = ''
as $$ select private.record_invoice_payment(p_invoice_id,p_amount,p_payment_date,p_payment_method,p_reference); $$;
revoke all on function public.record_invoice_payment(uuid,numeric,date,text,text) from public,anon;
grant execute on function public.record_invoice_payment(uuid,numeric,date,text,text) to authenticated;

drop trigger if exists sales_invoices_touch_updated_at on public.sales_invoices;
create trigger sales_invoices_touch_updated_at before update on public.sales_invoices
for each row execute function public.touch_updated_at();
create trigger sales_invoices_audit after insert or update or delete on public.sales_invoices
for each row execute function private.write_audit_log();
create trigger sales_invoice_items_audit after insert or update or delete on public.sales_invoice_items
for each row execute function private.write_audit_log();
create trigger invoice_payments_audit after insert or update or delete on public.invoice_payments
for each row execute function private.write_audit_log();
