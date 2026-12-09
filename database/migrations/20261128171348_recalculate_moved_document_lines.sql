-- ORVEX ERP migration 20261128171348 · recalculate_moved_document_lines
-- Captured from the applied Supabase migration history.


create or replace function private.recalculate_commercial_parent(p_table text,p_org uuid,p_parent uuid)
returns void language plpgsql security invoker set search_path = ''
as $$
declare v_sub numeric(14,2); v_tax numeric(14,2);
begin
  if p_table='sales_quote_items' then
    select coalesce(sum(quantity*unit_price),0),coalesce(sum(quantity*unit_price*tax_rate/100),0)
      into v_sub,v_tax from public.sales_quote_items where organization_id=p_org and quote_id=p_parent;
    update public.sales_quotes set subtotal=v_sub,tax_total=v_tax,total=v_sub+v_tax where organization_id=p_org and id=p_parent;
  elsif p_table='sales_order_items' then
    select coalesce(sum(quantity*unit_price),0),coalesce(sum(quantity*unit_price*tax_rate/100),0)
      into v_sub,v_tax from public.sales_order_items where organization_id=p_org and order_id=p_parent;
    update public.sales_orders set subtotal=v_sub,tax_total=v_tax,total=v_sub+v_tax where organization_id=p_org and id=p_parent;
  elsif p_table='purchase_order_items' then
    select coalesce(sum(quantity*unit_cost),0),coalesce(sum(quantity*unit_cost*tax_rate/100),0)
      into v_sub,v_tax from public.purchase_order_items where organization_id=p_org and purchase_order_id=p_parent;
    update public.purchase_orders set subtotal=v_sub,tax_total=v_tax,total=v_sub+v_tax where organization_id=p_org and id=p_parent;
  else
    raise exception 'Unsupported document line table';
  end if;
end;
$$;
revoke all on function private.recalculate_commercial_parent(text,uuid,uuid) from public,anon,authenticated;

create or replace function private.recalculate_document_totals()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare v_old_org uuid; v_old_parent uuid; v_new_org uuid; v_new_parent uuid;
begin
  if tg_op in ('UPDATE','DELETE') then
    v_old_org:=(to_jsonb(old)->>'organization_id')::uuid;
    if tg_table_name='sales_quote_items' then v_old_parent:=(to_jsonb(old)->>'quote_id')::uuid;
    elsif tg_table_name='sales_order_items' then v_old_parent:=(to_jsonb(old)->>'order_id')::uuid;
    else v_old_parent:=(to_jsonb(old)->>'purchase_order_id')::uuid; end if;
  end if;
  if tg_op in ('INSERT','UPDATE') then
    v_new_org:=(to_jsonb(new)->>'organization_id')::uuid;
    if tg_table_name='sales_quote_items' then v_new_parent:=(to_jsonb(new)->>'quote_id')::uuid;
    elsif tg_table_name='sales_order_items' then v_new_parent:=(to_jsonb(new)->>'order_id')::uuid;
    else v_new_parent:=(to_jsonb(new)->>'purchase_order_id')::uuid; end if;
  end if;
  if tg_op='DELETE' or (tg_op='UPDATE' and (v_old_org,v_old_parent) is distinct from (v_new_org,v_new_parent)) then
    perform private.recalculate_commercial_parent(tg_table_name,v_old_org,v_old_parent);
  end if;
  if tg_op='INSERT' or (tg_op='UPDATE' and (v_old_org,v_old_parent) is distinct from (v_new_org,v_new_parent)) then
    perform private.recalculate_commercial_parent(tg_table_name,v_new_org,v_new_parent);
  elsif tg_op='UPDATE' then
    perform private.recalculate_commercial_parent(tg_table_name,v_new_org,v_new_parent);
  end if;
  if tg_op='DELETE' then return old; else return new; end if;
end;
$$;
revoke all on function private.recalculate_document_totals() from public,anon,authenticated;

create or replace function private.recalculate_invoice_parent(p_org uuid,p_invoice uuid)
returns void language plpgsql security invoker set search_path = ''
as $$
declare v_sub numeric(14,2); v_tax numeric(14,2);
begin
  select coalesce(sum(quantity*unit_price),0),coalesce(sum(quantity*unit_price*tax_rate/100),0)
    into v_sub,v_tax from public.sales_invoice_items where organization_id=p_org and invoice_id=p_invoice;
  update public.sales_invoices set subtotal=v_sub,tax_total=v_tax,total=v_sub+v_tax
    where organization_id=p_org and id=p_invoice;
end;
$$;
revoke all on function private.recalculate_invoice_parent(uuid,uuid) from public,anon,authenticated;

create or replace function private.recalculate_invoice_totals()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare v_old_org uuid; v_old_invoice uuid; v_new_org uuid; v_new_invoice uuid;
begin
  if tg_op in ('UPDATE','DELETE') then
    v_old_org:=(to_jsonb(old)->>'organization_id')::uuid;
    v_old_invoice:=(to_jsonb(old)->>'invoice_id')::uuid;
  end if;
  if tg_op in ('INSERT','UPDATE') then
    v_new_org:=(to_jsonb(new)->>'organization_id')::uuid;
    v_new_invoice:=(to_jsonb(new)->>'invoice_id')::uuid;
  end if;
  if tg_op='DELETE' or (tg_op='UPDATE' and (v_old_org,v_old_invoice) is distinct from (v_new_org,v_new_invoice)) then
    perform private.recalculate_invoice_parent(v_old_org,v_old_invoice);
  end if;
  if tg_op='INSERT' or (tg_op='UPDATE' and (v_old_org,v_old_invoice) is distinct from (v_new_org,v_new_invoice)) then
    perform private.recalculate_invoice_parent(v_new_org,v_new_invoice);
  elsif tg_op='UPDATE' then
    perform private.recalculate_invoice_parent(v_new_org,v_new_invoice);
  end if;
  if tg_op='DELETE' then return old; else return new; end if;
end;
$$;
revoke all on function private.recalculate_invoice_totals() from public,anon,authenticated;
