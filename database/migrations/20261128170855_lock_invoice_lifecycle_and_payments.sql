-- ORVEX ERP migration 20261128170855 · lock_invoice_lifecycle_and_payments
-- Captured from the applied Supabase migration history.


drop policy if exists invoices_sales_draft_update on public.sales_invoices;
create policy invoices_sales_draft_update on public.sales_invoices for update to authenticated
  using (status='draft' and private.has_org_role(organization_id,array['sales']))
  with check (status='draft' and private.has_org_role(organization_id,array['sales']));

drop policy if exists invoice_items_insert on public.sales_invoice_items;
drop policy if exists invoice_items_update on public.sales_invoice_items;
drop policy if exists invoice_items_delete on public.sales_invoice_items;
create policy invoice_items_insert on public.sales_invoice_items for insert to authenticated
  with check (
    private.has_org_role(organization_id,array['owner','admin','finance','sales'])
    and exists(select 1 from public.sales_invoices i where i.id=invoice_id and i.organization_id=sales_invoice_items.organization_id and i.status='draft')
  );
create policy invoice_items_update on public.sales_invoice_items for update to authenticated
  using (
    private.has_org_role(organization_id,array['owner','admin','finance','sales'])
    and exists(select 1 from public.sales_invoices i where i.id=invoice_id and i.organization_id=sales_invoice_items.organization_id and i.status='draft')
  )
  with check (
    private.has_org_role(organization_id,array['owner','admin','finance','sales'])
    and exists(select 1 from public.sales_invoices i where i.id=invoice_id and i.organization_id=sales_invoice_items.organization_id and i.status='draft')
  );
create policy invoice_items_delete on public.sales_invoice_items for delete to authenticated
  using (
    private.has_org_role(organization_id,array['owner','admin','finance','sales'])
    and exists(select 1 from public.sales_invoices i where i.id=invoice_id and i.organization_id=sales_invoice_items.organization_id and i.status='draft')
  );

revoke insert,update,delete on public.invoice_payments from authenticated;
