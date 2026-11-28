-- ORVEX ERP migration 20261128171633 · enable_employee_approval_requests
-- Captured from the applied Supabase migration history.


drop policy if exists tenant_select on public.approval_requests;
create policy approval_requests_select on public.approval_requests for select to authenticated
  using (
    private.has_org_role(organization_id,array['owner','admin','manager','finance','sales','hr'])
    or requested_by=(select auth.uid())
  );
create policy approval_requests_employee_insert on public.approval_requests for insert to authenticated
  with check (
    requested_by=(select auth.uid())
    and private.has_org_role(organization_id,array['employee'])
  );
