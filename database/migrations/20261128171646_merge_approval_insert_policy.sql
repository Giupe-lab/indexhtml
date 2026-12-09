-- ORVEX ERP migration 20261128171646 · merge_approval_insert_policy
-- Captured from the applied Supabase migration history.


drop policy if exists tenant_insert on public.approval_requests;
drop policy if exists approval_requests_employee_insert on public.approval_requests;
create policy approval_requests_insert on public.approval_requests for insert to authenticated
  with check (
    private.has_org_role(organization_id,array['owner','admin','manager','finance','sales','hr'])
    or (requested_by=(select auth.uid()) and private.has_org_role(organization_id,array['employee']))
  );
