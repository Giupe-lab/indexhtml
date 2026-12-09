-- ORVEX ERP migration 20261128171423 · enforce_document_lifecycle_and_financial_integrity
-- Captured from the applied Supabase migration history.


-- Line items become immutable once their parent document leaves draft.
drop policy if exists tenant_insert on public.sales_quote_items;
drop policy if exists tenant_update on public.sales_quote_items;
drop policy if exists tenant_delete on public.sales_quote_items;
create policy quote_items_insert on public.sales_quote_items for insert to authenticated
  with check (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_quotes q where q.id=quote_id and q.organization_id=sales_quote_items.organization_id and q.status='draft'));
create policy quote_items_update on public.sales_quote_items for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_quotes q where q.id=quote_id and q.organization_id=sales_quote_items.organization_id and q.status='draft'))
  with check (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_quotes q where q.id=quote_id and q.organization_id=sales_quote_items.organization_id and q.status='draft'));
create policy quote_items_delete on public.sales_quote_items for delete to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_quotes q where q.id=quote_id and q.organization_id=sales_quote_items.organization_id and q.status='draft'));

drop policy if exists tenant_insert on public.sales_order_items;
drop policy if exists tenant_update on public.sales_order_items;
drop policy if exists tenant_delete on public.sales_order_items;
create policy order_items_insert on public.sales_order_items for insert to authenticated
  with check (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_orders o where o.id=order_id and o.organization_id=sales_order_items.organization_id and o.status='draft'));
create policy order_items_update on public.sales_order_items for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_orders o where o.id=order_id and o.organization_id=sales_order_items.organization_id and o.status='draft'))
  with check (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_orders o where o.id=order_id and o.organization_id=sales_order_items.organization_id and o.status='draft'));
create policy order_items_delete on public.sales_order_items for delete to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','manager','sales'])
    and exists(select 1 from public.sales_orders o where o.id=order_id and o.organization_id=sales_order_items.organization_id and o.status='draft'));

drop policy if exists tenant_insert on public.purchase_order_items;
drop policy if exists tenant_update on public.purchase_order_items;
drop policy if exists tenant_delete on public.purchase_order_items;
create policy purchase_items_insert on public.purchase_order_items for insert to authenticated
  with check (private.has_org_role(organization_id,array['owner','admin','manager','finance'])
    and exists(select 1 from public.purchase_orders p where p.id=purchase_order_id and p.organization_id=purchase_order_items.organization_id and p.status='draft'));
create policy purchase_items_update on public.purchase_order_items for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','manager','finance'])
    and exists(select 1 from public.purchase_orders p where p.id=purchase_order_id and p.organization_id=purchase_order_items.organization_id and p.status='draft'))
  with check (private.has_org_role(organization_id,array['owner','admin','manager','finance'])
    and exists(select 1 from public.purchase_orders p where p.id=purchase_order_id and p.organization_id=purchase_order_items.organization_id and p.status='draft'));
create policy purchase_items_delete on public.purchase_order_items for delete to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','manager','finance'])
    and exists(select 1 from public.purchase_orders p where p.id=purchase_order_id and p.organization_id=purchase_order_items.organization_id and p.status='draft'));

alter table public.sales_orders add constraint sales_orders_quote_once unique (organization_id,quote_id);

create or replace function private.confirm_sales_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.sales_orders%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.sales_orders where id=p_order_id for update;
  if not found or not private.has_org_role(v_order.organization_id,array['owner','admin','manager','sales']) then raise exception 'Order not found or access denied'; end if;
  if v_order.status<>'draft' then raise exception 'Only draft orders can be confirmed'; end if;
  if not exists(select 1 from public.sales_order_items where organization_id=v_order.organization_id and order_id=v_order.id) then raise exception 'Add at least one order line first'; end if;
  update public.sales_orders set status='confirmed' where id=v_order.id;
  return v_order.id;
end;
$$;
revoke all on function private.confirm_sales_order(uuid) from public,anon;
grant execute on function private.confirm_sales_order(uuid) to authenticated;
create or replace function public.confirm_sales_order(p_order_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.confirm_sales_order(p_order_id); $$;
revoke all on function public.confirm_sales_order(uuid) from public,anon;
grant execute on function public.confirm_sales_order(uuid) to authenticated;

create or replace function private.cancel_sales_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.sales_orders%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.sales_orders where id=p_order_id for update;
  if not found or not private.has_org_role(v_order.organization_id,array['owner','admin','manager','sales']) then raise exception 'Order not found or access denied'; end if;
  if v_order.status not in ('draft','confirmed') then raise exception 'Only draft or confirmed orders can be cancelled'; end if;
  update public.sales_orders set status='cancelled' where id=v_order.id;
  return v_order.id;
end;
$$;
revoke all on function private.cancel_sales_order(uuid) from public,anon;
grant execute on function private.cancel_sales_order(uuid) to authenticated;
create or replace function public.cancel_sales_order(p_order_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.cancel_sales_order(p_order_id); $$;
revoke all on function public.cancel_sales_order(uuid) from public,anon;
grant execute on function public.cancel_sales_order(uuid) to authenticated;

create or replace function private.fulfill_sales_order(p_order_id uuid,p_warehouse_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.sales_orders%rowtype; v_line record; v_org uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.sales_orders where id=p_order_id for update;
  if not found then raise exception 'Order not found'; end if;
  v_org:=v_order.organization_id;
  if not private.has_org_role(v_org,array['owner','admin','manager','sales']) then raise exception 'Access denied'; end if;
  if v_order.status not in ('confirmed','processing') then raise exception 'Only confirmed or processing orders can be fulfilled'; end if;
  if not exists(select 1 from public.warehouses where id=p_warehouse_id and organization_id=v_org and active) then raise exception 'Active warehouse not found'; end if;
  if not exists(select 1 from public.sales_order_items where organization_id=v_org and order_id=p_order_id) then raise exception 'Order has no detail lines'; end if;
  for v_line in select * from public.sales_order_items where organization_id=v_org and order_id=p_order_id loop
    if v_line.product_id is not null then
      perform private.post_stock_movement(v_line.product_id,p_warehouse_id,'issue',v_line.quantity,v_line.unit_price,'Evasione ordine '||v_order.order_number);
    end if;
  end loop;
  update public.sales_orders set status='fulfilled' where id=p_order_id;
  insert into public.finance_transactions(organization_id,kind,category,description,amount,transaction_date,status,created_by,customer_id,reference_code)
    values(v_org,'income','Vendite','Ordine vendita '||v_order.order_number||' · da incassare',v_order.total,current_date,'draft',auth.uid(),v_order.customer_id,v_order.order_number);
  return p_order_id;
end;
$$;
revoke all on function private.fulfill_sales_order(uuid,uuid) from public,anon;
grant execute on function private.fulfill_sales_order(uuid,uuid) to authenticated;

create or replace function private.create_invoice_from_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.sales_orders%rowtype; v_invoice uuid; v_number text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.sales_orders where id=p_order_id;
  if not found or not private.has_org_role(v_order.organization_id,array['owner','admin','finance','sales']) then raise exception 'Order not found or access denied'; end if;
  if v_order.status<>'fulfilled' then raise exception 'Only fulfilled orders can be invoiced'; end if;
  if exists(select 1 from public.sales_invoices where organization_id=v_order.organization_id and sales_order_id=v_order.id) then raise exception 'An invoice already exists for this order'; end if;
  if not exists(select 1 from public.sales_order_items where organization_id=v_order.organization_id and order_id=v_order.id) then raise exception 'Order has no detail lines'; end if;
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
revoke all on function private.create_invoice_from_order(uuid) from public,anon;
grant execute on function private.create_invoice_from_order(uuid) to authenticated;
create or replace function public.create_invoice_from_order(p_order_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.create_invoice_from_order(p_order_id); $$;
revoke all on function public.create_invoice_from_order(uuid) from public,anon;
grant execute on function public.create_invoice_from_order(uuid) to authenticated;

create or replace function private.issue_sales_invoice(p_invoice_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_invoice public.sales_invoices%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_invoice from public.sales_invoices where id=p_invoice_id for update;
  if not found or not private.has_org_role(v_invoice.organization_id,array['owner','admin','finance']) then raise exception 'Invoice not found or issue permission denied'; end if;
  if v_invoice.status<>'draft' then raise exception 'Only draft invoices can be issued'; end if;
  if v_invoice.total<=0 then raise exception 'Invoice total must be greater than zero'; end if;
  update public.sales_invoices set status='issued',issue_date=coalesce(issue_date,current_date) where id=p_invoice_id;
  return p_invoice_id;
end;
$$;
revoke all on function private.issue_sales_invoice(uuid) from public,anon;
grant execute on function private.issue_sales_invoice(uuid) to authenticated;
create or replace function public.issue_sales_invoice(p_invoice_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.issue_sales_invoice(p_invoice_id); $$;
revoke all on function public.issue_sales_invoice(uuid) from public,anon;
grant execute on function public.issue_sales_invoice(uuid) to authenticated;

revoke insert,update,delete on public.sales_invoices from authenticated;
revoke insert,update,delete on public.sales_invoice_items from authenticated;

create or replace function private.guard_business_record_delete()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if tg_table_name='sales_orders' and old.status not in ('draft','cancelled') then
    raise exception 'Only draft or cancelled sales orders can be deleted';
  elsif tg_table_name='sales_quotes' and old.status='converted' then
    raise exception 'Converted quotes are part of the sales history and cannot be deleted';
  elsif tg_table_name='purchase_orders' then
    if old.status not in ('draft','cancelled') or exists(select 1 from public.purchase_order_items i where i.organization_id=old.organization_id and i.purchase_order_id=old.id and i.received_quantity>0) then
      raise exception 'Purchase orders with a submitted or received lifecycle cannot be deleted';
    end if;
  elsif tg_table_name='finance_transactions' and old.status='posted' then
    raise exception 'Posted financial movements cannot be deleted; void them instead';
  end if;
  return old;
end;
$$;
revoke all on function private.guard_business_record_delete() from public,anon,authenticated;
drop trigger if exists sales_orders_guard_delete on public.sales_orders;
create trigger sales_orders_guard_delete before delete on public.sales_orders for each row execute function private.guard_business_record_delete();
drop trigger if exists sales_quotes_guard_delete on public.sales_quotes;
create trigger sales_quotes_guard_delete before delete on public.sales_quotes for each row execute function private.guard_business_record_delete();
drop trigger if exists purchase_orders_guard_delete on public.purchase_orders;
create trigger purchase_orders_guard_delete before delete on public.purchase_orders for each row execute function private.guard_business_record_delete();
drop trigger if exists finance_transactions_guard_delete on public.finance_transactions;
create trigger finance_transactions_guard_delete before delete on public.finance_transactions for each row execute function private.guard_business_record_delete();
