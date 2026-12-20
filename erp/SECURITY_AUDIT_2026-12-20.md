# ORVEX ERP — Security and release audit

**Audit date:** 20 December 2026  
**Scope:** ORVEX application repository `Giupe-lab/indexhtml/erp` and its connected Supabase project.  
**Purpose:** Record verified controls, current warnings and release blockers. This is an internal engineering review, not a certification or independent penetration test.

## Verified live status

- Supabase project status: `ACTIVE_HEALTHY`.
- Region: EU West (Ireland).
- GitHub Actions workflow `ORVEX ERP checks`: successful for the post-merge source commit `525e946239a5929dde64a67d9a923d5b1d777094` (push run `50666425503`, run number 276), including fresh-database migration application and buyer ZIP creation.
- PostgreSQL catalogue query: 31 public application tables; all 31 have Row Level Security enabled.
- PostgreSQL catalogue query: 118 policies on public tables.
- Policy review query: no public table policy with an unconditional `USING (true)` or `WITH CHECK (true)`; no policy targets `anon`.
- Grants query: no direct `anon` table grants on public tables.
- Function review: no application-owned public function was found executable by `anon`. The four new HR RPCs are `SECURITY DEFINER`, granted to `authenticated`, and have no `anon`/`PUBLIC` execute grant. The 376 catalogue-level `anon` execute privileges returned by the broad query belong to extension-owned functions, not application RPCs. The advisor's public-extension warning is associated with `btree_gist`, installed in `public` and owned by the Supabase-managed `supabase_admin` role; do not treat extension-owned helper functions as ORVEX RPC endpoints.
- HR performance: the Supabase advisor initially identified a missing index on the `(organization_id, employee_id)` foreign key. Migration `20261220194146_employee_leave_org_employee_fk_index.sql` has been applied live; catalogue verification confirms `employee_leave_org_employee_fk_idx` exists, and the missing-FK-index finding is no longer reported.
- HR leave workflow: `employee_leave_requests` has RLS enabled and one workspace-scoped SELECT policy; direct `anon` table grants are zero. The four authenticated RPCs handle account linking, employee-bound submission, manager/HR review, and requester cancellation. Requests include overlap protection, audit entries and notifications. Browser acceptance and cross-workspace role tests remain open.
- Existing database regression tests documented in `QA_CHECKLIST.md` cover tenant separation, cross-tenant read/write rejection, approval membership revocation, inventory cost valuation, and workspace provisioning. These are SQL-level tests, not complete browser end-to-end tests.

## Current Supabase advisor findings

### Warning — leaked password protection disabled

Supabase Auth's compromised-password check is disabled. The project is on the Free plan; the existing product documentation records this protection as a Pro-and-above feature. Keep strong password requirements and review MFA options, but do not claim this control is enabled. Reassess if the plan changes.

Documentation: https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection

### Warning — extension installed in public

The `btree_gist` extension is installed in the exposed `public` schema. The same database contains a separate `bookly_pro` schema and an exclusion constraint/index using this extension. No live relocation was attempted: first prepare and test a migration that preserves extension operator-class dependencies and existing indexes, then apply it in a controlled release.

Documentation: https://supabase.com/docs/guides/database/database-linter?lint=0014_extension_in_public

### Informational — unused indexes

The advisor reports unused indexes across schemas, including `bookly_pro` and other low-usage objects. The HR foreign-key index finding has been fixed; the remaining unused-index findings are informational. This is not sufficient evidence to drop them: the project has a limited workload history and some indexes support infrequent but important operations. Do not remove indexes without workload measurements and a dependency review.

## Release blockers still open

The following must be completed before unrestricted customer onboarding:

1. Full browser/API end-to-end tests with at least two organizations and each role, including cross-tenant read, insert, update and delete attempts.
2. Live verification of signup, email confirmation, password recovery, invitation acceptance, redirect URLs and production email delivery.
3. Full browser verification of uploads and signed downloads with two separate organizations.
4. Backup configuration and a successful restore drill; monitoring, alerting and incident-response procedures.
5. Accessibility and compatibility checks across current desktop/mobile browsers.
6. Independent security review and GDPR/legal documentation.
7. Italian statutory accounting and electronic invoicing (SDI/XML, VAT/tax rules, credit notes, numbering and retention) remain out of scope. Current invoices and finance movements are operational records only, not certified accounting or tax documents.

## Product engineering priorities

1. Close the browser/API acceptance suite and release gates before adding more high-risk workflows.
2. Improve large-dataset performance with measured server-side filtering/pagination and export jobs; current list views load tenant records in pages from the API and paginate the retrieved set in the browser.
3. Add a customer-facing portal only with dedicated tenant-scoped policies, invitation/identity model and separate acceptance tests.
4. Add HR attendance/payroll, POS and fixed-assets only after their data model, permissions, audit trail and transactional workflows are designed and tested.
5. Keep the Codester list price unchanged at **$21** while increasing verified product value and documentation quality.

## Integrity note

The public demo is a separate, read-only presentation with fictional sample data. Its simulated actions are not live ERP operations. The live application uses authenticated Supabase access and tenant-scoped database policies. Never describe demo interactions as completed business transactions.
