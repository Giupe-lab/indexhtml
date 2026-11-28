-- ORVEX ERP migration 20261128171046 · invoice_policy_and_index_cleanup
-- Captured from the applied Supabase migration history.


drop policy if exists invoices_sales_draft_update on public.sales_invoices;
drop policy if exists invoices_update on public.sales_invoices;
create policy invoices_update on public.sales_invoices for update to authenticated
  using (
    private.has_org_role(organization_id,array['owner','admin','finance'])
    or (status='draft' and private.has_org_role(organization_id,array['sales']))
  )
  with check (
    private.has_org_role(organization_id,array['owner','admin','finance'])
    or (status='draft' and private.has_org_role(organization_id,array['sales']))
  );
create index if not exists sales_invoices_created_by_idx on public.sales_invoices(created_by);
create index if not exists sales_invoices_customer_idx on public.sales_invoices(organization_id,customer_id);
