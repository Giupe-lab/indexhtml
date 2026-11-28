-- ORVEX ERP migration 20261128171455 · guard_order_and_approval_status_transitions
-- Captured from the applied Supabase migration history.


create or replace function private.guard_lifecycle_status()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if tg_table_name='sales_orders' and new.status is distinct from old.status
     and coalesce(current_setting('orvex.sales_order_transition',true),'')<>'on' then
    raise exception 'Sales order status can only change through validated workflow actions';
  elsif tg_table_name='purchase_orders' and new.status is distinct from old.status
     and coalesce(current_setting('orvex.purchase_order_transition',true),'')<>'on' then
    raise exception 'Purchase order status can only change through validated workflow actions';
  elsif tg_table_name='approval_requests' and new.status is distinct from old.status
     and coalesce(current_setting('orvex.approval_transition',true),'')<>'on' then
    raise exception 'Approval status can only change through the approval workflow';
  end if;
  return new;
end;
$$;
revoke all on function private.guard_lifecycle_status() from public,anon,authenticated;
drop trigger if exists sales_orders_guard_status on public.sales_orders;
create trigger sales_orders_guard_status before update of status on public.sales_orders for each row execute function private.guard_lifecycle_status();
drop trigger if exists purchase_orders_guard_status on public.purchase_orders;
create trigger purchase_orders_guard_status before update of status on public.purchase_orders for each row execute function private.guard_lifecycle_status();
drop trigger if exists approval_requests_guard_status on public.approval_requests;
create trigger approval_requests_guard_status before update of status on public.approval_requests for each row execute function private.guard_lifecycle_status();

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
  perform set_config('orvex.sales_order_transition','on',true);
  update public.sales_orders set status='confirmed' where id=v_order.id;
  return v_order.id;
end;
$$;
create or replace function private.cancel_sales_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.sales_orders%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.sales_orders where id=p_order_id for update;
  if not found or not private.has_org_role(v_order.organization_id,array['owner','admin','manager','sales']) then raise exception 'Order not found or access denied'; end if;
  if v_order.status not in ('draft','confirmed') then raise exception 'Only draft or confirmed orders can be cancelled'; end if;
  perform set_config('orvex.sales_order_transition','on',true);
  update public.sales_orders set status='cancelled' where id=v_order.id;
  return v_order.id;
end;
$$;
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
  perform set_config('orvex.sales_order_transition','on',true);
  update public.sales_orders set status='fulfilled' where id=p_order_id;
  insert into public.finance_transactions(organization_id,kind,category,description,amount,transaction_date,status,created_by,customer_id,reference_code)
    values(v_org,'income','Vendite','Ordine vendita '||v_order.order_number||' · da incassare',v_order.total,current_date,'draft',auth.uid(),v_order.customer_id,v_order.order_number);
  return p_order_id;
end;
$$;

create or replace function private.submit_purchase_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.purchase_orders%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.purchase_orders where id=p_order_id for update;
  if not found or not private.has_org_role(v_order.organization_id,array['owner','admin','manager','finance']) then raise exception 'Purchase order not found or access denied'; end if;
  if v_order.status<>'draft' then raise exception 'Only draft purchase orders can be submitted'; end if;
  if not exists(select 1 from public.purchase_order_items where organization_id=v_order.organization_id and purchase_order_id=v_order.id) then raise exception 'Add at least one purchase order line first'; end if;
  perform set_config('orvex.purchase_order_transition','on',true);
  update public.purchase_orders set status='ordered' where id=v_order.id;
  return v_order.id;
end;
$$;
revoke all on function private.submit_purchase_order(uuid) from public,anon;
grant execute on function private.submit_purchase_order(uuid) to authenticated;
create or replace function public.submit_purchase_order(p_order_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.submit_purchase_order(p_order_id); $$;
revoke all on function public.submit_purchase_order(uuid) from public,anon;
grant execute on function public.submit_purchase_order(uuid) to authenticated;

create or replace function private.cancel_purchase_order(p_order_id uuid)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.purchase_orders%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.purchase_orders where id=p_order_id for update;
  if not found or not private.has_org_role(v_order.organization_id,array['owner','admin','manager','finance']) then raise exception 'Purchase order not found or access denied'; end if;
  if v_order.status not in ('draft','ordered') then raise exception 'Only draft or unreceived purchase orders can be cancelled'; end if;
  if exists(select 1 from public.purchase_order_items where organization_id=v_order.organization_id and purchase_order_id=v_order.id and received_quantity>0) then raise exception 'A purchase order with received quantities cannot be cancelled';
  end if;
  perform set_config('orvex.purchase_order_transition','on',true);
  update public.purchase_orders set status='cancelled' where id=v_order.id;
  return v_order.id;
end;
$$;
revoke all on function private.cancel_purchase_order(uuid) from public,anon;
grant execute on function private.cancel_purchase_order(uuid) to authenticated;
create or replace function public.cancel_purchase_order(p_order_id uuid)
returns uuid language sql security invoker set search_path = ''
as $$ select private.cancel_purchase_order(p_order_id); $$;
revoke all on function public.cancel_purchase_order(uuid) from public,anon;
grant execute on function public.cancel_purchase_order(uuid) to authenticated;

create or replace function private.receive_purchase_order(p_order_id uuid,p_warehouse_id uuid,p_lines jsonb)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_order public.purchase_orders%rowtype; v_line jsonb; v_item public.purchase_order_items%rowtype;
  v_qty numeric(14,3); v_org uuid; v_remaining numeric(14,3); v_all_received boolean;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into v_order from public.purchase_orders where id=p_order_id for update;
  if not found then raise exception 'Purchase order not found'; end if;
  v_org:=v_order.organization_id;
  if not private.has_org_role(v_org,array['owner','admin','manager','finance']) then raise exception 'Receiving permission denied'; end if;
  if v_order.status not in ('ordered','partially_received') then raise exception 'Only ordered purchase orders can be received'; end if;
  if not exists(select 1 from public.warehouses where id=p_warehouse_id and organization_id=v_org and active) then raise exception 'Active warehouse not found'; end if;
  if jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines)=0 then raise exception 'Select at least one purchase order line'; end if;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    select * into v_item from public.purchase_order_items
      where id=(v_line->>'item_id')::uuid and organization_id=v_org and purchase_order_id=p_order_id for update;
    if not found then raise exception 'Purchase order line not found'; end if;
    if v_item.product_id is null then raise exception 'Every received line must reference a product'; end if;
    v_qty:=nullif(v_line->>'quantity','')::numeric;
    v_remaining:=v_item.quantity-v_item.received_quantity;
    if v_qty is null or v_qty<=0 or v_qty>v_remaining then raise exception 'Invalid received quantity for %, remaining %',v_item.description,v_remaining; end if;
    perform private.post_stock_movement(v_item.product_id,p_warehouse_id,'receipt',v_qty,v_item.unit_cost,'Ricezione ordine acquisto '||v_order.purchase_number);
    update public.purchase_order_items set received_quantity=received_quantity+v_qty where id=v_item.id;
  end loop;
  select bool_and(received_quantity>=quantity) into v_all_received
    from public.purchase_order_items where organization_id=v_org and purchase_order_id=p_order_id;
  perform set_config('orvex.purchase_order_transition','on',true);
  update public.purchase_orders set status=case when v_all_received then 'received' else 'partially_received' end where id=p_order_id;
  return p_order_id;
end;
$$;
create or replace function private.decide_approval_request(p_request_id uuid,p_decision text,p_note text default null)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_request public.approval_requests%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_decision not in ('approved','rejected') then raise exception 'Invalid decision'; end if;
  select * into v_request from public.approval_requests where id=p_request_id for update;
  if not found or not private.has_org_role(v_request.organization_id,array['owner','admin','manager']) then raise exception 'Request not found or approval permission denied'; end if;
  if v_request.status<>'pending' then raise exception 'This request has already been processed'; end if;
  perform set_config('orvex.approval_transition','on',true);
  update public.approval_requests set status=p_decision,decided_by=auth.uid(),decided_at=now(),decision_note=nullif(trim(p_note),'') where id=p_request_id;
  insert into public.notifications(organization_id,user_id,title,body,category)
    values(v_request.organization_id,v_request.requested_by,case when p_decision='approved' then 'Richiesta approvata' else 'Richiesta rifiutata' end,
      v_request.title||case when nullif(trim(p_note),'') is null then '' else ' · '||trim(p_note) end,'approval');
  return p_request_id;
end;
$$;
