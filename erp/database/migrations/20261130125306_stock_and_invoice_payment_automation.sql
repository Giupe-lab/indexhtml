-- ORVEX ERP migration 20261130125306 · stock_and_invoice_payment_automation
-- Temporary trigger automation added during a review; migration 35 removes it because the validated
-- stock and payment RPC workflows already maintain these totals and remain authoritative.

create or replace function public.rebuild_warehouse_product_stock(p_org uuid, p_warehouse uuid, p_product uuid)
returns void
language plpgsql
set search_path = public
as $$
declare
  movement record;
  running_qty numeric(14,3) := 0;
begin
  for movement in
    select movement_type, quantity
    from public.stock_movements
    where organization_id = p_org
      and warehouse_id = p_warehouse
      and product_id = p_product
    order by movement_date asc, created_at asc, id asc
  loop
    if movement.movement_type = 'receipt' then
      running_qty := running_qty + movement.quantity;
    elsif movement.movement_type = 'issue' then
      running_qty := running_qty - movement.quantity;
    elsif movement.movement_type = 'adjustment' then
      running_qty := movement.quantity;
    end if;
  end loop;

  insert into public.warehouse_stock (organization_id, warehouse_id, product_id, quantity, updated_at)
  values (p_org, p_warehouse, p_product, running_qty, now())
  on conflict (organization_id, warehouse_id, product_id)
  do update set quantity = excluded.quantity, updated_at = now();

  update public.products p
  set stock_qty = coalesce((
    select sum(ws.quantity)
    from public.warehouse_stock ws
    where ws.organization_id = p_org and ws.product_id = p_product
  ), 0)
  where p.organization_id = p_org and p.id = p_product;
end;
$$;

create or replace function public.sync_stock_movement()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if tg_op in ('UPDATE','DELETE') then
    perform public.rebuild_warehouse_product_stock(old.organization_id, old.warehouse_id, old.product_id);
  end if;
  if tg_op in ('INSERT','UPDATE') then
    perform public.rebuild_warehouse_product_stock(new.organization_id, new.warehouse_id, new.product_id);
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

drop trigger if exists stock_movement_sync on public.stock_movements;
create trigger stock_movement_sync
after insert or update or delete on public.stock_movements
for each row execute function public.sync_stock_movement();

create or replace function public.sync_invoice_payment_totals()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  v_org uuid;
  v_invoice uuid;
  v_paid numeric(14,2);
begin
  if tg_op = 'DELETE' then
    v_org := old.organization_id; v_invoice := old.invoice_id;
  else
    v_org := new.organization_id; v_invoice := new.invoice_id;
  end if;

  select coalesce(sum(amount),0) into v_paid
  from public.invoice_payments
  where organization_id = v_org and invoice_id = v_invoice;

  update public.sales_invoices
  set amount_paid = v_paid,
      status = case
        when status in ('draft','void') then status
        when v_paid >= total and total > 0 then 'paid'
        when v_paid > 0 then 'partially_paid'
        when due_date is not null and due_date < current_date then 'overdue'
        else 'issued'
      end,
      updated_at = now()
  where organization_id = v_org and id = v_invoice;

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

drop trigger if exists invoice_payment_totals_sync on public.invoice_payments;
create trigger invoice_payment_totals_sync
after insert or update or delete on public.invoice_payments
for each row execute function public.sync_invoice_payment_totals();
