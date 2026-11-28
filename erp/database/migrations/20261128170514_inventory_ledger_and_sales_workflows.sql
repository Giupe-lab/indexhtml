-- ORVEX ERP migration 20261128170514 · inventory_ledger_and_sales_workflows
-- Captured from the applied Supabase migration history.


-- Inventory ledger is authoritative: direct edits to stock tables are blocked.
create or replace function public.post_stock_movement(
  p_product_id uuid,p_warehouse_id uuid,p_movement_type text,p_quantity numeric,
  p_unit_cost numeric default 0,p_reason text default null
)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_org_id uuid; v_current numeric(14,3); v_next numeric(14,3); v_movement_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_movement_type not in ('receipt','issue','adjustment') then raise exception 'Invalid movement type'; end if;
  if p_quantity is null or p_quantity<=0 then raise exception 'Quantity must be greater than zero'; end if;
  if p_unit_cost is null or p_unit_cost<0 then raise exception 'Unit cost cannot be negative'; end if;
  select p.organization_id into v_org_id from public.products p where p.id=p_product_id;
  if v_org_id is null or not private.has_org_role(v_org_id,array['owner','admin','manager','sales','finance']) then
    raise exception 'Product not found or access denied';
  end if;
  if not exists(select 1 from public.warehouses w where w.id=p_warehouse_id and w.organization_id=v_org_id and w.active) then
    raise exception 'Active warehouse not found in this organization';
  end if;
  insert into public.warehouse_stock(organization_id,warehouse_id,product_id,quantity)
    values(v_org_id,p_warehouse_id,p_product_id,0)
    on conflict(organization_id,warehouse_id,product_id) do nothing;
  select ws.quantity into v_current from public.warehouse_stock ws
    where ws.organization_id=v_org_id and ws.warehouse_id=p_warehouse_id and ws.product_id=p_product_id for update;
  if p_movement_type='receipt' then v_next:=v_current+p_quantity;
  elsif p_movement_type='issue' then
    if v_current<p_quantity then raise exception 'Insufficient stock: available %, requested %',v_current,p_quantity; end if;
    v_next:=v_current-p_quantity;
  else v_next:=p_quantity;
  end if;
  update public.warehouse_stock set quantity=v_next,updated_at=now()
    where organization_id=v_org_id and warehouse_id=p_warehouse_id and product_id=p_product_id;
  perform set_config('orvex.stock_movement','on',true);
  update public.products p set stock_qty=(
    select coalesce(sum(ws.quantity),0) from public.warehouse_stock ws
    where ws.organization_id=v_org_id and ws.product_id=p_product_id
  ) where p.id=p_product_id;
  insert into public.stock_movements(organization_id,product_id,warehouse_id,movement_type,quantity,unit_cost,reason,created_by)
    values(v_org_id,p_product_id,p_warehouse_id,p_movement_type,p_quantity,p_unit_cost,p_reason,auth.uid())
    returning id into v_movement_id;
  return v_movement_id;
end;
$$;
revoke all on function public.post_stock_movement(uuid,uuid,text,numeric,numeric,text) from public,anon;
grant execute on function public.post_stock_movement(uuid,uuid,text,numeric,numeric,text) to authenticated;
revoke insert,update,delete on public.warehouse_stock from authenticated;
revoke insert,update,delete on public.stock_movements from authenticated;

create or replace function private.guard_product_stock_qty()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if new.stock_qty is distinct from old.stock_qty
    and coalesce(current_setting('orvex.stock_movement',true),'')<>'on' then
    raise exception 'Stock quantity can only be changed through a validated stock movement.';
  end if;
  return new;
end;
$$;
drop trigger if exists products_guard_stock_qty on public.products;
create trigger products_guard_stock_qty before update of stock_qty on public.products
for each row execute function private.guard_product_stock_qty();
revoke all on function private.guard_product_stock_qty() from public,anon,authenticated;

-- Recalculate commercial document totals from their detail rows.
create or replace function private.recalculate_document_totals()
returns trigger language plpgsql set search_path = ''
as $$
declare v_org uuid; v_parent uuid; v_sub numeric(14,2); v_tax numeric(14,2); v_total numeric(14,2);
begin
  if tg_op='DELETE' then
    v_org:=(to_jsonb(old)->>'organization_id')::uuid;
    if tg_table_name='sales_quote_items' then v_parent:=(to_jsonb(old)->>'quote_id')::uuid;
    elsif tg_table_name='sales_order_items' then v_parent:=(to_jsonb(old)->>'order_id')::uuid;
    else v_parent:=(to_jsonb(old)->>'purchase_order_id')::uuid; end if;
  else
    v_org:=(to_jsonb(new)->>'organization_id')::uuid;
    if tg_table_name='sales_quote_items' then v_parent:=(to_jsonb(new)->>'quote_id')::uuid;
    elsif tg_table_name='sales_order_items' then v_parent:=(to_jsonb(new)->>'order_id')::uuid;
    else v_parent:=(to_jsonb(new)->>'purchase_order_id')::uuid; end if;
  end if;
  if tg_table_name='purchase_order_items' then
    select coalesce(sum(quantity*unit_cost),0),coalesce(sum(quantity*unit_cost*tax_rate/100),0)
      into v_sub,v_tax from public.purchase_order_items where organization_id=v_org and purchase_order_id=v_parent;
    v_total:=v_sub+v_tax;
    update public.purchase_orders set subtotal=v_sub,tax_total=v_tax,total=v_total
      where organization_id=v_org and id=v_parent;
  elsif tg_table_name='sales_quote_items' then
    select coalesce(sum(quantity*unit_price),0),coalesce(sum(quantity*unit_price*tax_rate/100),0)
      into v_sub,v_tax from public.sales_quote_items where organization_id=v_org and quote_id=v_parent;
    v_total:=v_sub+v_tax;
    update public.sales_quotes set subtotal=v_sub,tax_total=v_tax,total=v_total
      where organization_id=v_org and id=v_parent;
  else
    select coalesce(sum(quantity*unit_price),0),coalesce(sum(quantity*unit_price*tax_rate/100),0)
      into v_sub,v_tax from public.sales_order_items where organization_id=v_org and order_id=v_parent;
    v_total:=v_sub+v_tax;
    update public.sales_orders set subtotal=v_sub,tax_total=v_tax,total=v_total
      where organization_id=v_org and id=v_parent;
  end if;
  if tg_op='DELETE' then return old; else return new; end if;
end;
$$;
revoke all on function private.recalculate_document_totals() from public,anon,authenticated;
drop trigger if exists quote_items_recalculate on public.sales_quote_items;
create trigger quote_items_recalculate after insert or update or delete on public.sales_quote_items
for each row execute function private.recalculate_document_totals();
drop trigger if exists order_items_recalculate on public.sales_order_items;
create trigger order_items_recalculate after insert or update or delete on public.sales_order_items
for each row execute function private.recalculate_document_totals();
drop trigger if exists purchase_items_recalculate on public.purchase_order_items;
create trigger purchase_items_recalculate after insert or update or delete on public.purchase_order_items
for each row execute function private.recalculate_document_totals();

create or replace function public.create_sales_order_from_quote(p_quote_id uuid)
returns uuid language plpgsql security invoker set search_path = ''
as $$
declare v_quote public.sales_quotes%rowtype; v_order uuid; v_number text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_quote from public.sales_quotes where id=p_quote_id for update;
  if not found or not private.has_org_role(v_quote.organization_id,array['owner','admin','manager','sales']) then
    raise exception 'Quote not found or access denied';
  end if;
  if v_quote.status<>'accepted' then raise exception 'Only accepted quotes can be converted'; end if;
  if not exists(select 1 from public.sales_quote_items where organization_id=v_quote.organization_id and quote_id=v_quote.id) then
    raise exception 'Add at least one quote line before conversion';
  end if;
  v_number:='SO-'||to_char(current_date,'YYYYMMDD')||'-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));
  insert into public.sales_orders(organization_id,order_number,customer_id,quote_id,status,order_date,subtotal,tax_total,total,notes,created_by)
    values(v_quote.organization_id,v_number,v_quote.customer_id,v_quote.id,'draft',current_date,v_quote.subtotal,v_quote.tax_total,v_quote.total,v_quote.notes,auth.uid())
    returning id into v_order;
  insert into public.sales_order_items(organization_id,order_id,product_id,description,quantity,unit_price,tax_rate)
    select organization_id,v_order,product_id,description,quantity,unit_price,tax_rate
    from public.sales_quote_items where organization_id=v_quote.organization_id and quote_id=v_quote.id;
  update public.sales_quotes set status='converted' where id=v_quote.id;
  return v_order;
end;
$$;
revoke all on function public.create_sales_order_from_quote(uuid) from public,anon;
grant execute on function public.create_sales_order_from_quote(uuid) to authenticated;

create or replace function public.fulfill_sales_order(p_order_id uuid,p_warehouse_id uuid)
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
  if not exists(select 1 from public.warehouses where id=p_warehouse_id and organization_id=v_org and active) then
    raise exception 'Active warehouse not found';
  end if;
  if not exists(select 1 from public.sales_order_items where organization_id=v_org and order_id=p_order_id) then
    raise exception 'Order has no detail lines';
  end if;
  for v_line in select * from public.sales_order_items where organization_id=v_org and order_id=p_order_id loop
    if v_line.product_id is null then raise exception 'Every order line must reference a product before fulfilment'; end if;
    perform public.post_stock_movement(v_line.product_id,p_warehouse_id,'issue',v_line.quantity,v_line.unit_price,'Evasione ordine '||v_order.order_number);
  end loop;
  update public.sales_orders set status='fulfilled' where id=p_order_id;
  insert into public.finance_transactions(organization_id,kind,category,description,amount,transaction_date,status,created_by,customer_id,reference_code)
    values(v_org,'income','Vendite','Ordine vendita '||v_order.order_number||' · da incassare',v_order.total,current_date,'draft',auth.uid(),v_order.customer_id,v_order.order_number);
  return p_order_id;
end;
$$;
revoke all on function public.fulfill_sales_order(uuid,uuid) from public,anon;
grant execute on function public.fulfill_sales_order(uuid,uuid) to authenticated;
