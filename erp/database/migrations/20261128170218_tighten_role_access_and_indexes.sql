-- ORVEX ERP migration 20261128170218 · tighten_role_access_and_indexes
-- Captured from the applied Supabase migration history.


-- Tighten policies after initial tenant expansion and remove superseded permissive policies.
drop policy if exists "members manage customers in org" on public.customers;
drop policy if exists "members manage deals in org" on public.deals;
drop policy if exists "members manage finance in org" on public.finance_transactions;
drop policy if exists "members manage products in org" on public.products;
drop policy if exists "members manage projects in org" on public.projects;
drop policy if exists "members manage project tasks in org" on public.project_tasks;
drop policy if exists organizations_id_org_unique on public.organizations;

-- Sensitive modules are visible only to their responsible roles.
drop policy if exists tenant_select on public.finance_transactions;
create policy finance_select on public.finance_transactions for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance']));
create policy finance_insert on public.finance_transactions for insert to authenticated
  with check (private.has_org_role(organization_id,array['owner','admin','finance']));
create policy finance_update on public.finance_transactions for update to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance']))
  with check (private.has_org_role(organization_id,array['owner','admin','finance']));
create policy finance_delete on public.finance_transactions for delete to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','finance']));

drop policy if exists tenant_select on public.employees;
create policy employees_select on public.employees for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','hr']));
drop policy if exists tenant_select on public.departments;
create policy departments_select on public.departments for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin','hr']));
drop policy if exists tenant_select on public.audit_logs;
create policy audit_logs_select on public.audit_logs for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin']));
drop policy if exists tenant_select on public.organization_invitations;
create policy invitations_select on public.organization_invitations for select to authenticated
  using (private.has_org_role(organization_id,array['owner','admin']));

-- Ensure all foreign-key lookups are index-supported.
create index if not exists deals_customer_same_org_idx on public.deals(organization_id,customer_id);
create index if not exists tasks_project_same_org_idx on public.project_tasks(organization_id,project_id);
create index if not exists finance_customer_same_org_idx on public.finance_transactions(organization_id,customer_id);
create index if not exists finance_supplier_same_org_idx on public.finance_transactions(organization_id,supplier_id);
create index if not exists departments_manager_idx on public.departments(organization_id,manager_employee_id);
create index if not exists employees_auth_user_idx on public.employees(auth_user_id);
create index if not exists employees_department_idx on public.employees(organization_id,department_id);
create index if not exists approval_requests_requested_by_idx on public.approval_requests(requested_by);
create index if not exists approval_requests_decided_by_idx on public.approval_requests(decided_by);
create index if not exists approval_steps_approver_idx on public.approval_steps(approver_user_id);
create index if not exists audit_logs_actor_idx on public.audit_logs(actor_user_id);
create index if not exists documents_uploaded_by_idx on public.documents(uploaded_by);
create index if not exists invitations_invited_by_idx on public.organization_invitations(invited_by);
create index if not exists notifications_org_idx on public.notifications(organization_id);
create index if not exists purchase_orders_supplier_idx on public.purchase_orders(organization_id,supplier_id);
create index if not exists purchase_orders_created_by_idx on public.purchase_orders(created_by);
create index if not exists purchase_order_items_parent_idx on public.purchase_order_items(organization_id,purchase_order_id);
create index if not exists purchase_order_items_product_idx on public.purchase_order_items(organization_id,product_id);
create index if not exists sales_orders_customer_idx on public.sales_orders(organization_id,customer_id);
create index if not exists sales_orders_quote_idx on public.sales_orders(organization_id,quote_id);
create index if not exists sales_orders_created_by_idx on public.sales_orders(created_by);
create index if not exists sales_order_items_parent_idx on public.sales_order_items(organization_id,order_id);
create index if not exists sales_order_items_product_idx on public.sales_order_items(organization_id,product_id);
create index if not exists sales_quotes_customer_idx on public.sales_quotes(organization_id,customer_id);
create index if not exists sales_quotes_deal_idx on public.sales_quotes(organization_id,deal_id);
create index if not exists sales_quotes_created_by_idx on public.sales_quotes(created_by);
create index if not exists sales_quote_items_parent_idx on public.sales_quote_items(organization_id,quote_id);
create index if not exists sales_quote_items_product_idx on public.sales_quote_items(organization_id,product_id);
create index if not exists stock_movements_warehouse_idx on public.stock_movements(organization_id,warehouse_id);
create index if not exists stock_movements_created_by_idx on public.stock_movements(created_by);
