-- ORVEX ERP migration 20261128170231 · workspace_provisioning_and_stock_posting
-- Captured from the applied Supabase migration history.


create or replace function public.create_organization(p_name text)
returns uuid language plpgsql security invoker set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_org_id uuid;
  v_name text := nullif(trim(p_name), '');
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if v_name is null or length(v_name) < 2 or length(v_name) > 120 then
    raise exception 'Organization name must contain 2 to 120 characters';
  end if;
  insert into public.organizations (name, slug, created_by)
  values (v_name, regexp_replace(lower(v_name), '[^a-z0-9]+', '-', 'g') || '-' || left(gen_random_uuid()::text, 8), v_user_id)
  returning id into v_org_id;
  insert into public.organization_members (organization_id, user_id, role)
  values (v_org_id, v_user_id, 'owner');
  insert into public.warehouses (organization_id,code,name,is_default)
  values (v_org_id,'MAIN','Magazzino principale',true);
  insert into public.company_settings (organization_id,legal_name,currency,timezone)
  values (v_org_id,v_name,'EUR','Europe/Rome');
  return v_org_id;
end;
$$;
revoke all on function public.create_organization(text) from public, anon;
grant execute on function public.create_organization(text) to authenticated;

create or replace function public.post_stock_movement(
  p_product_id uuid,
  p_warehouse_id uuid,
  p_movement_type text,
  p_quantity numeric,
  p_unit_cost numeric default 0,
  p_reason text default null
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_org_id uuid;
  v_current numeric(14,3);
  v_next numeric(14,3);
  v_movement_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_movement_type not in ('receipt','issue','adjustment') then raise exception 'Invalid movement type'; end if;
  if p_quantity is null or p_quantity <= 0 then raise exception 'Quantity must be greater than zero'; end if;
  if p_unit_cost is null or p_unit_cost < 0 then raise exception 'Unit cost cannot be negative'; end if;

  select p.organization_id into v_org_id
  from public.products p
  where p.id=p_product_id;
  if v_org_id is null or not private.has_org_role(v_org_id,array['owner','admin','manager','sales','finance','hr']) then
    raise exception 'Product not found or access denied';
  end if;
  if not exists (select 1 from public.warehouses w where w.id=p_warehouse_id and w.organization_id=v_org_id) then
    raise exception 'Warehouse not found in this organization';
  end if;

  insert into public.warehouse_stock (organization_id,warehouse_id,product_id,quantity)
  values (v_org_id,p_warehouse_id,p_product_id,0)
  on conflict (organization_id,warehouse_id,product_id) do nothing;

  select ws.quantity into v_current
  from public.warehouse_stock ws
  where ws.organization_id=v_org_id and ws.warehouse_id=p_warehouse_id and ws.product_id=p_product_id
  for update;

  if p_movement_type='receipt' then
    v_next := v_current + p_quantity;
  elsif p_movement_type='issue' then
    if v_current < p_quantity then raise exception 'Insufficient stock: available %, requested %',v_current,p_quantity; end if;
    v_next := v_current - p_quantity;
  else
    v_next := p_quantity;
  end if;

  update public.warehouse_stock
    set quantity=v_next,updated_at=now()
    where organization_id=v_org_id and warehouse_id=p_warehouse_id and product_id=p_product_id;

  update public.products p
    set stock_qty=(select coalesce(sum(ws.quantity),0) from public.warehouse_stock ws
      where ws.organization_id=v_org_id and ws.product_id=p_product_id)
    where p.id=p_product_id;

  insert into public.stock_movements
    (organization_id,product_id,warehouse_id,movement_type,quantity,unit_cost,reason,created_by)
  values (v_org_id,p_product_id,p_warehouse_id,p_movement_type,p_quantity,p_unit_cost,p_reason,auth.uid())
  returning id into v_movement_id;
  return v_movement_id;
end;
$$;
revoke all on function public.post_stock_movement(uuid,uuid,text,numeric,numeric,text) from public, anon;
grant execute on function public.post_stock_movement(uuid,uuid,text,numeric,numeric,text) to authenticated;
