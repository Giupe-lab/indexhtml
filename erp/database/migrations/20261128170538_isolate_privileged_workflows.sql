-- ORVEX ERP migration 20261128170538 · isolate_privileged_workflows
-- Captured from the applied Supabase migration history.


alter table public.organizations drop constraint if exists organizations_id_org_unique;

create or replace function private.accept_org_invitation(p_token text)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_inv public.organization_invitations%rowtype; v_email text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  v_email:=lower(coalesce(auth.jwt()->>'email',''));
  if length(coalesce(p_token,''))<32 then raise exception 'Invalid invitation'; end if;
  select * into v_inv from public.organization_invitations i
    where i.token_hash=encode(extensions.digest(p_token,'sha256'),'hex')
      and i.accepted_at is null and i.expires_at>now()
    limit 1 for update;
  if not found or lower(v_inv.email)<>v_email then raise exception 'Invitation invalid, expired, or email mismatch'; end if;
  insert into public.organization_members(organization_id,user_id,role)
    values(v_inv.organization_id,auth.uid(),v_inv.role)
    on conflict(organization_id,user_id) do nothing;
  update public.organization_invitations set accepted_at=now() where id=v_inv.id;
  insert into public.notifications(organization_id,user_id,title,body,category)
    values(v_inv.organization_id,auth.uid(),'Accesso workspace attivato','Sei entrato nel workspace aziendale.','system');
  return v_inv.organization_id;
end;
$$;
revoke all on function private.accept_org_invitation(text) from public,anon;
grant execute on function private.accept_org_invitation(text) to authenticated;
create or replace function public.accept_org_invitation(p_token text)
returns uuid language sql security invoker set search_path = ''
as $$ select private.accept_org_invitation(p_token); $$;
revoke all on function public.accept_org_invitation(text) from public,anon;
grant execute on function public.accept_org_invitation(text) to authenticated;

create or replace function private.post_stock_movement(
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
  else v_next:=p_quantity; end if;
  update public.warehouse_stock set quantity=v_next,updated_at=now()
    where organization_id=v_org_id and warehouse_id=p_warehouse_id and product_id=p_product_id;
  perform set_config('orvex.stock_movement','on',true);
  update public.products p set stock_qty=(select coalesce(sum(ws.quantity),0) from public.warehouse_stock ws
    where ws.organization_id=v_org_id and ws.product_id=p_product_id) where p.id=p_product_id;
  insert into public.stock_movements(organization_id,product_id,warehouse_id,movement_type,quantity,unit_cost,reason,created_by)
    values(v_org_id,p_product_id,p_warehouse_id,p_movement_type,p_quantity,p_unit_cost,p_reason,auth.uid())
    returning id into v_movement_id;
  return v_movement_id;
end;
$$;
revoke all on function private.post_stock_movement(uuid,uuid,text,numeric,numeric,text) from public,anon;
grant execute on function private.post_stock_movement(uuid,uuid,text,numeric,numeric,text) to authenticated;
create or replace function public.post_stock_movement(
  p_product_id uuid,p_warehouse_id uuid,p_movement_type text,p_quantity numeric,
  p_unit_cost numeric default 0,p_reason text default null
)
returns uuid language sql security invoker set search_path = ''
as $$ select private.post_stock_movement(p_product_id,p_warehouse_id,p_movement_type,p_quantity,p_unit_cost,p_reason); $$;
revoke all on function public.post_stock_movement(uuid,uuid,text,numeric,numeric,text) from public,anon;
grant execute on function public.post_stock_movement(uuid,uuid,text,numeric,numeric,text) to authenticated;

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
    if v_line.product_id is null then raise exception 'Every order line must reference a product before fulfilment'; end if;
    perform private.post_stock_movement(v_line.product_id,p_warehouse_id,'issue',v_line.quantity,v_line.unit_price,'Evasione ordine '||v_order.order_number);
  end loop;
  update public.sales_orders set status='fulfilled' where id=p_order_id;
  insert into public.finance_transactions(organization_id,kind,category,description,amount,transaction_date,status,created_by,customer_id,reference_code)
    values(v_org,'income','Vendite','Ordine vendita '||v_order.order_number||' · da incassare',v_order.total,current_date,'draft',auth.uid(),v_order.customer_id,v_order.order_number);
  return p_order_id;
end;
$$;
revoke all on function private.fulfill_sales_order(uuid,uuid) from public,anon;
grant execute on function private.fulfill_sales_order(uuid,uuid) to authenticated;
create or replace function public.fulfill_sales_order(p_order_id uuid,p_warehouse_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.fulfill_sales_order(p_order_id,p_warehouse_id); $$;
revoke all on function public.fulfill_sales_order(uuid,uuid) from public,anon;
grant execute on function public.fulfill_sales_order(uuid,uuid) to authenticated;
