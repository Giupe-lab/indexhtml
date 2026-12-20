# ORVEX ERP — Enterprise Management Platform

ORVEX is an independent ERP product. It is built as a multi-tenant web application: every company works in its own workspace, and database access is scoped to the authenticated organization.

## Purchase ORVEX

- Official Codester product page: https://www.codester.com/items/78839/orvex-erp-enterprise-management-platform?ref=giuseppedattilo

## Application

- Product landing page: https://giupe-lab.github.io/indexhtml/erp/ (public presentation page with feature overview and demo links).
- Application URL: https://giupe-lab.github.io/indexhtml/erp/app.html
- Public interactive demo: https://giupe-lab.github.io/indexhtml/erp/demo.html (read-only presentation with simulated, fictional data; not connected to production records).
- Product capability and scope overview: `PRODUCT_OVERVIEW.md`.
- Buyer installation guide: `BUYER_INSTALLATION_GUIDE.md`.
- End-user guide: `USER_GUIDE.md`.
- HR leave workflow: `database/migrations/20261220190000_employee_leave_requests.sql`.
- HR foreign-key performance index: `database/migrations/20261220194146_employee_leave_org_employee_fk_index.sql`.
- Latest security and release audit: `SECURITY_AUDIT_2026-12-20.md`.
- Frontend: static HTML/CSS/JavaScript hosted on GitHub Pages.
- Backend: dedicated Supabase project `gumdmiqarhbcsjqhimei`, region EU West (Ireland).
- Client dependency: Supabase JS `2.49.1`, pinned in `app.js`.
- Only the public publishable key is present in the browser. The service-role key is not used by the frontend.

## Modules implemented

| Area | Current capabilities |
|---|---|
| Dashboard | Workspace KPIs, operational summaries, six-month income/expense chart and recent records based on the authenticated tenant's live data |
| Analytics & Reports | Date-filtered sales, posted finance movements, purchases, open pipeline and low-stock watchlist; CSV export of period data |
| Public demo | Separate responsive, interactive showcase with fictional company metrics and clearly disclosed simulated data; no Supabase connection or write operations |
| Data tools | Module search, 25-row pagination, tenant-scoped record loading in 1,000-row API batches, CSV export and validated CSV import with preview for customers, suppliers, products, projects and departments |
| CRM & Sales | Customers, opportunities, quotes, quote lines, sales orders and order lines |
| Procurement | Suppliers, purchase orders and purchase order lines |
| Inventory | Product catalog, multiple warehouses, warehouse balances, stock ledger, receipts, issues and adjustments |
| Projects | Projects and task records |
| Finance | Operational income/expense register, invoice drafts/issue, payment tracking and reconciliation entries |
| HR | Departments and employee records, secure employee-account linking, leave/permission requests, role-restricted decisions, audit events and notifications |
| Documents | Private Supabase Storage bucket, upload, metadata and time-limited signed download |
| Approvals | Approval requests, manager decisions and requester notifications |
| Administration | Company profile, multi-workspace switching, member role management, expiring email-bound invitation links, notifications and audit history |

## Important business workflows

- A quote can be converted into a sales order only after it is marked accepted; sales and purchase order status changes use validated database workflows rather than direct status edits.
- Quote, sales-order and purchase-order totals are recalculated from their detail lines.
- Sales-order fulfilment checks stock, values each warehouse issue at the product's cost price (not its selling price), marks the order fulfilled and creates a draft income transaction for follow-up by Finance. A rolled-back database regression test verified the cost valuation, stock balance and order transition without leaving fixture records.
- Purchase-order receiving validates remaining quantities, posts warehouse receipts and updates the received/partially-received status. Submitted order lines are locked.
- Fulfilled sales orders can generate operational invoice drafts; finance users can issue them and record partial/full payments. Payment records update the invoice balance and create posted income movements.
- Stock balances cannot be edited directly by the browser; stock changes go through a validated database function and are recorded in the stock ledger.
- Invitation links expire after seven days and can only be accepted by an account using the invited email address.
- Employee leave requests are submitted through an account-linked employee profile, prevent overlapping pending/approved date ranges, and can only be reviewed by owner/admin/manager/HR; state transitions are audited and notify the requester.
- Owners/admins can switch workspaces and manage membership roles; the database prevents admins from promoting another admin and prevents removal of the final owner.

## Security and data architecture

- Row Level Security is enabled on all 31 public application tables.
- The anonymous `anon` role has no direct privileges on public tables, sequences or existing public-schema functions. Existing and future public-schema functions also have no inherited `PUBLIC` EXECUTE grant; existing authenticated grants are retained, and default privileges prevent new public tables/sequences from being granted to `anon` by the migration owner.
- Tenant relationships use organization-scoped foreign keys where applicable.
- Sensitive HR, Finance, invitation and audit data have role-specific read/write policies.
- Storage uses a private bucket with organization-folder authorization; its object policies require authenticated membership in the organization folder.
- A catalogue audit confirmed that all 31 public tables have RLS enabled and at least one policy; 118 policies were reviewed, all scoped to `authenticated`, with no broad `USING (true)` / `WITH CHECK (true)` policy.
- Approval-request visibility requires current organization membership even when the requester is reading their own request, preventing access from lingering after membership removal. Direct `anon` table/sequence grants are revoked; default grants for new public tables, sequences and functions created by the `postgres` migration owner are closed to `anon` and `PUBLIC`. Supabase-managed `supabase_admin` default ACLs could not be changed with the available database role and remain an explicit operational review item for objects created by that role.
- Privileged workflows are isolated in the non-exposed `private` schema; public RPC endpoints are SECURITY INVOKER wrappers.
- Audit events are written by database triggers and are not directly editable from the client.
- The 10 December 2026 security check reports one warning: leaked-password protection is disabled. Supabase makes this feature available on Pro and above; enable it on plans that support it, and enforce strong password rules and MFA as appropriate. Platform Owner access was verified with RLS, a self-row-only read policy, no client write privileges, and a `SECURITY INVOKER` boolean RPC.

## Platform ownership and isolation

- ORVEX is managed as an independent product; the global Platform Owner identity is separate from customer workspaces.
- The global Platform Owner identity is stored in the non-exposed `private.platform_owners` table and seeded to the verified initial account UID. Workspace roles (such as `owner`) remain separate.
- `public.is_platform_owner()` is a read-only `SECURITY INVOKER` identity check, executable only by authenticated users; it returns a boolean.
- The private owner table has RLS with a self-row `SELECT` policy; client roles have no write privileges. The table is not in the exposed API schema.
- The Platform Owner console is UI-gated by this database check. It currently provides ownership/governance status only; global administrative actions are not enabled until they have dedicated server-side authorization and safe workflows.
- Tenant users may use available ERP modules within their own workspace, but never receive global platform administration or code/deployment controls.

## Automated quality gates

A GitHub Actions workflow runs on changes under `erp/**` and checks:

- JavaScript module syntax with Node 22.
- Matching sidebar navigation entries and module sections.
- Public demo disclosure and sign-in link checks.
- Platform Owner UI gate and direct-route guard markers.
- Platform Owner migration identity, RLS policy, and least-privilege markers.
- Cache-busting version consistency.
- Obvious privileged credential markers in browser code.

Workflow: `.github/workflows/orvex-erp-check.yml`. Static checks are not a substitute for browser-based end-to-end testing or independent security review.

## Repository layout

- `index.html`: application shell and responsive design system.
- `demo.html`: public, read-only product showcase with fictional demo metrics.
- `app.js`: authentication, navigation, CRUD interfaces and business workflows.
- `database/schema.sql`: original bootstrap schema.
- `database/migrations/`: versioned SQL migrations in the same order recorded by the live Supabase project.
- `database/migrations/README.md`: migration and deployment notes.
- `QA_CHECKLIST.md`: required end-to-end acceptance and release tests.

## Customer-first product scope

The public landing page and `PRODUCT_OVERVIEW.md` distinguish implemented workflows, buyer-side configuration, optional custom integrations and features not included in the standard build. No payment gateway (including Stripe) is required for the standard ERP workflows. External integrations must be scoped and tested only when a customer requirement justifies them.

## Remaining work before commercial launch

ORVEX has a much broader functional foundation now, but it is **not yet certified or ready for unrestricted production onboarding**. The following items require real-world validation and/or external configuration:

1. End-to-end tests with at least two separate organizations and multiple user roles, including negative tests for cross-tenant access.
2. Live sign-up, email confirmation, password recovery, invitation acceptance and SMTP delivery tests using real inboxes.
3. Full browser testing on desktop/mobile, accessibility checks, server-side pagination, loading states and robust error recovery. Password reset and invite redirects still need live inbox verification.
4. Italian electronic invoicing (SDI), XML generation/transmission, tax/VAT rules, credit notes, statutory numbering/retention and accountant review. The invoice area is an operational invoice/payment workflow, not certified accounting software.
5. Subscription plans, payment provider integration, licensing, onboarding and customer support operations.
6. Backup/restore drills, retention policy, monitoring/alerting, incident response and operational ownership.
7. GDPR/legal review: privacy notice, terms, data processing agreement, retention/deletion procedures, processor inventory and customer contracts.
8. Security review of role matrix, MFA policy, invitation abuse controls, file scanning, audit retention and penetration testing.
9. Production domain, SMTP provider, environment separation and documented release/rollback procedure.

These are launch gates, not cosmetic improvements. Do not use the current build for sensitive production company records until the remaining validation and legal/security work has been completed.

## Development notes

Apply the SQL files in `database/migrations/` in timestamp order to a fresh Supabase project. Do not run them against an existing production database without first checking its migration history and taking a backup. Keep ORVEX changes inside `erp/`; the repository root also contains the separate My PnL project.
