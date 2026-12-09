-- ORVEX ERP migration 20261128170607 · purchase_order_receiving_workflow
-- Captured from the applied Supabase migration history.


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
    if v_qty is null or v_qty<=0 or v_qty>v_remaining then
      raise exception 'Invalid received quantity for %, remaining %',v_item.description,v_remaining;
    end if;
    perform private.post_stock_movement(v_item.product_id,p_warehouse_id,'receipt',v_qty,v_item.unit_cost,'Ricezione ordine acquisto '||v_order.purchase_number);
    update public.purchase_order_items set received_quantity=received_quantity+v_qty where id=v_item.id;
  end loop;
  select bool_and(received_quantity>=quantity) into v_all_received
    from public.purchase_order_items where organization_id=v_org and purchase_order_id=p_order_id;
  update public.purchase_orders set status=case when v_all_received then 'received' else 'partially_received' end where id=p_order_id;
  return p_order_id;
end;
$$;
revoke all on function private.receive_purchase_order(uuid,uuid,jsonb) from public,anon;
grant execute on function private.receive_purchase_order(uuid,uuid,jsonb) to authenticated;
create or replace function public.receive_purchase_order(p_order_id uuid,p_warehouse_id uuid,p_lines jsonb)
returns uuid language sql security invoker set search_path = ''
as $$ select private.receive_purchase_order(p_order_id,p_warehouse_id,p_lines); $$;
revoke all on function public.receive_purchase_order(uuid,uuid,jsonb) from public,anon;
grant execute on function public.receive_purchase_order(uuid,uuid,jsonb) to authenticated;
