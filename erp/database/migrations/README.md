# ORVEX database migrations

The numbered SQL files in this directory reproduce the ORVEX schema and security hardening for a new, empty Supabase project. They are packaged for buyer installation; never use this sequence to overwrite an existing database.

Apply them in ascending timestamp order to reproduce the current database from a fresh project. The first file is the initial schema; subsequent files add enterprise modules, tenant/role security, private document storage, inventory and commercial workflows, approvals, and purchase receiving.

## Rules

- Never apply this directory blindly to an existing database. Compare its migration history first.
- Back up the database before applying schema changes to a live environment.
- Keep migrations additive and forward-only where possible; use a new migration to correct a prior migration.
- Never put a Supabase service-role/secret key in frontend code or repository files.
- Keep every exposed public table protected by RLS and explicitly review grants as well as policies.
- The available migration role cannot alter `supabase_admin` default privileges; any Supabase-managed objects created by that role require explicit ACL review before exposure.
- Test role access and cross-tenant isolation after every authorization change.

## Applied migration sequence

1. `20261128121714_initial_erp_schema.sql`
2. `20261128170154_enterprise_modules_and_tenant_security.sql`
3. `20261128170218_tighten_role_access_and_indexes.sql`
4. `20261128170231_workspace_provisioning_and_stock_posting.sql`
5. `20261128170245_invitations_and_audit_trail.sql`
6. `20261128170256_fix_invitation_crypto_schema.sql`
7. `20261128170309_private_document_storage.sql`
8. `20261128170514_inventory_ledger_and_sales_workflows.sql`
9. `20261128170538_isolate_privileged_workflows.sql`
10. `20261128170549_approval_decisions_and_audit_coverage.sql`
11. `20261128170607_purchase_order_receiving_workflow.sql`
12. `20261128170639_same_tenant_hr_and_task_assignments.sql`
13. `20261128170842_sales_invoicing_and_payment_tracking.sql`
14. `20261128170855_lock_invoice_lifecycle_and_payments.sql`
15. `20261128171004_workspace_member_role_administration.sql`
16. `20261128171046_invoice_policy_and_index_cleanup.sql`
17. `20261128171207_harden_member_write_permissions.sql`
18. `20261128171215_isolate_workspace_bootstrap_from_direct_dml.sql`
19. `20261128171313_scope_invitation_creation_to_workspace.sql`
20. `20261128171348_recalculate_moved_document_lines.sql`
21. `20261128171423_enforce_document_lifecycle_and_financial_integrity.sql`
22. `20261128171455_guard_order_and_approval_status_transitions.sql`

The authoritative applied state is the migration history in the dedicated Supabase project. If this repository and the hosted project ever disagree, stop and reconcile them before deploying.

23. `20261128171633_enable_employee_approval_requests.sql`

24. `20261128171646_merge_approval_insert_policy.sql`

25. `20261129113620_platform_owner_identity.sql`

26. `20261129113852_platform_owner_invoker_rls.sql`

27. `20261129151409_revoke_anon_table_privileges.sql`

28. `20261129151544_revoke_anon_default_function_execute.sql`

29. `20261129153000_scope_approval_request_select_to_members.sql`

30. `20261129154000_revoke_anon_public_function_execute.sql`

31. `20261129155000_revoke_public_function_execute.sql`

32. `20261129164000_correct_inventory_cost_on_sales_fulfillment.sql`

33. `20261130125306_stock_and_invoice_payment_automation.sql` (temporary migration; superseded by migration 35 below).

34. `20261130125509_recalculate_invoice_payments_on_move.sql` (temporary migration; superseded by migration 35 below).

35. `20261130125719_remove_duplicate_stock_payment_triggers.sql` (removes the duplicate trigger path; the existing validated RPC workflows remain authoritative).


36. `20261130131113_gdpr_revoke_authenticated_truncate.sql` (revokes TRUNCATE from authenticated client sessions and closes the default grant for future tables created by the postgres migration owner).\n37. `20261128_tenant_hardening.sql` (final tenant-hardening migration; apply after all preceding migrations).
