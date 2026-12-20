# ORVEX database migrations

Apply the SQL files below to a new, empty Supabase project in this exact order. Run one file at a time and stop if any fails. The organization owner column is added immediately after the initial schema because later enterprise policies and workspace provisioning depend on it. The tenant-hardening migration is intentionally applied last.

Never run this sequence against an existing application database. The dedicated ORVEX Supabase project has its own migration history; compare and reconcile before applying any production change.

## Ordered migration sequence

1. `20261128121714_initial_erp_schema.sql`
2. `20261128165000_add_organization_created_by.sql`
3. `20261128170154_enterprise_modules_and_tenant_security.sql`
4. `20261128170218_tighten_role_access_and_indexes.sql`
5. `20261128170231_workspace_provisioning_and_stock_posting.sql`
6. `20261128170245_invitations_and_audit_trail.sql`
7. `20261128170256_fix_invitation_crypto_schema.sql`
8. `20261128170309_private_document_storage.sql`
9. `20261128170514_inventory_ledger_and_sales_workflows.sql`
10. `20261128170538_isolate_privileged_workflows.sql`
11. `20261128170549_approval_decisions_and_audit_coverage.sql`
12. `20261128170607_purchase_order_receiving_workflow.sql`
13. `20261128170639_same_tenant_hr_and_task_assignments.sql`
14. `20261128170842_sales_invoicing_and_payment_tracking.sql`
15. `20261128170855_lock_invoice_lifecycle_and_payments.sql`
16. `20261128171004_workspace_member_role_administration.sql`
17. `20261128171046_invoice_policy_and_index_cleanup.sql`
18. `20261128171207_harden_member_write_permissions.sql`
19. `20261128171215_isolate_workspace_bootstrap_from_direct_dml.sql`
20. `20261128171313_scope_invitation_creation_to_workspace.sql`
21. `20261128171348_recalculate_moved_document_lines.sql`
22. `20261128171423_enforce_document_lifecycle_and_financial_integrity.sql`
23. `20261128171455_guard_order_and_approval_status_transitions.sql`
24. `20261128171633_enable_employee_approval_requests.sql`
25. `20261128171646_merge_approval_insert_policy.sql`
26. `20261129113620_platform_owner_identity.sql`
27. `20261129113852_platform_owner_invoker_rls.sql`
28. `20261129151409_revoke_anon_table_privileges.sql`
29. `20261129151544_revoke_anon_default_function_execute.sql`
30. `20261129153000_scope_approval_request_select_to_members.sql`
31. `20261129154000_revoke_anon_public_function_execute.sql`
32. `20261129155000_revoke_public_function_execute.sql`
33. `20261129164000_correct_inventory_cost_on_sales_fulfillment.sql`
34. `20261130125306_stock_and_invoice_payment_automation.sql`
35. `20261130125509_recalculate_invoice_payments_on_move.sql`
36. `20261130125719_remove_duplicate_stock_payment_triggers.sql`
37. `20261130131113_gdpr_revoke_authenticated_truncate.sql`
38. `20261220190000_employee_leave_requests.sql`
39. `20261220194146_employee_leave_org_employee_fk_index.sql`
40. `20261128_tenant_hardening.sql`

Never put a Supabase secret/service-role key in browser code.