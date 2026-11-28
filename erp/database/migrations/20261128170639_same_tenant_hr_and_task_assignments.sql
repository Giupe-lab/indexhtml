-- ORVEX ERP migration 20261128170639 · same_tenant_hr_and_task_assignments
-- Captured from the applied Supabase migration history.


alter table public.employees drop constraint if exists employees_organization_id_department_id_fkey;
alter table public.employees add constraint employees_department_same_org_fk
  foreign key (organization_id,department_id) references public.departments(organization_id,id)
  on delete set null (department_id);
alter table public.departments drop constraint if exists departments_manager_fk;
alter table public.departments add constraint departments_manager_fk
  foreign key (organization_id,manager_employee_id) references public.employees(organization_id,id)
  on delete set null (manager_employee_id);
alter table public.project_tasks add column if not exists assigned_employee_id uuid;
alter table public.project_tasks add constraint tasks_assigned_employee_same_org_fk
  foreign key (organization_id,assigned_employee_id) references public.employees(organization_id,id)
  on delete set null (assigned_employee_id);
create index if not exists project_tasks_assigned_employee_idx on public.project_tasks(organization_id,assigned_employee_id);
