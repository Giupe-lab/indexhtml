-- ORVEX ERP migration 20261130125509 · recalculate_invoice_payments_on_move
-- Correct the temporary payment trigger to recalculate both the old and new invoice
-- when a payment's invoice_id is changed. Migration 35 removes this duplicate path.

create or replace function public.rebuild_invoice_payment_totals(p_org uuid, p_invoice uuid)
returns void
language plpgsql
set search_path = public
as $$
declare
  v_paid numeric(14,2);
begin
  select coalesce(sum(amount),0) into v_paid
  from public.invoice_payments
  where organization_id = p_org and invoice_id = p_invoice;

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
  where organization_id = p_org and id = p_invoice;
end;
$$;

create or replace function public.sync_invoice_payment_totals()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if tg_op in ('UPDATE','DELETE') then
    perform public.rebuild_invoice_payment_totals(old.organization_id, old.invoice_id);
  end if;
  if tg_op in ('INSERT','UPDATE') then
    perform public.rebuild_invoice_payment_totals(new.organization_id, new.invoice_id);
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;
