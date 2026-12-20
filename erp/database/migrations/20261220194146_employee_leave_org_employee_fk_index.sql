-- Cover the tenant-scoped employee foreign key with a matching composite index.
-- This improves FK checks and joins without changing or deleting application data.
create index if not exists employee_leave_org_employee_fk_idx
  on public.employee_leave_requests (organization_id, employee_id);
