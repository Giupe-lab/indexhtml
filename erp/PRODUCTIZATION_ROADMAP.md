# ORVEX ERP — Productization Roadmap

ORVEX is managed as an independent product. This roadmap is a living release plan; items are not considered complete until verified.

## Product principles

- Tenant companies can use all enabled ERP modules independently without impacting other companies.
- Tenant data remains isolated and company-owned.
- Platform source code, platform security, global configuration, releases, and module architecture are controlled exclusively by the designated ORVEX Platform Owner.
- Preserve data and avoid disruptive releases; validate changes before rollout.
- Do not market a workflow as legally compliant or production-certified unless the relevant compliance work and independent review are complete.

## P0 — Release safety and trust

- [ ] Execute full browser QA with real accounts and at least two organizations.
- [ ] Verify cross-tenant read/write denial for every table, Storage object, and RPC.
- [ ] Test each role against both UI access and database authorization.
- [ ] Verify signup, email confirmation, password reset, invitations, expiry, logout and session refresh.
- [ ] Enable leaked-password protection in Supabase Auth and record the result.
- [ ] Review backup/restore and recovery procedures.
- [ ] Review logging, monitoring, privacy, retention and incident-response basics.
- [ ] Establish migration rollback and release notes for each change.

## P1 — Core business usability

- [ ] Add consistent loading, empty, error, success and retry states to every module.
- [ ] Improve form validation and confirm destructive actions.
- [ ] Ensure searchable/paginated lists remain usable with larger datasets.
- [ ] Verify currency, date, decimal, tax and timezone formatting.
- [ ] Complete role-by-role workflows for sales, purchasing, inventory, finance, HR and approvals.
- [x] Implement employee leave requests with tenant-scoped RLS, employee-bound submission, role-restricted review, cancellation, audit trail, notifications and secure HR account linking (browser acceptance tests remain open).
- [ ] Review accessibility: keyboard navigation, focus states, contrast and semantic labels.
- [ ] Validate responsive layouts on mobile, tablet and desktop.

## P2 — Commercial ERP depth

- [ ] Define configurable company numbering rules for quotes, orders and invoices.
- [ ] Add richer reporting with date ranges, export and drill-down.
- [ ] Improve audit history visibility and filters.
- [ ] Build module enable/disable catalogue with safe tenant configuration.
- [ ] Add onboarding wizard and clear sample/demo data option that never mixes with real company data.
- [ ] Add user activity and notification preferences.

## P3 — Platform Owner console

- [ ] Company/tenant directory with status and safe administrative workflows.
- [ ] Global module catalogue and tenant entitlement controls.
- [ ] Release/version status and controlled rollout.
- [ ] Platform health/diagnostics and audit trail.
- [ ] Admin actions must use server-side authorization, audit logs, confirmation, and reversible workflows where possible.
- [ ] Keep source/deployment/security controls private to Platform Owner; never rely only on hidden UI.

## P4 — Italian commercial readiness

- [ ] Assess Italian electronic invoicing requirements and SDI/XML integration separately.
- [ ] Assess statutory accounting, tax reporting, document retention and privacy obligations.
- [ ] Obtain professional review before presenting ORVEX as a compliant accounting or e-invoicing system.
- [ ] Prepare customer terms, privacy notices, data processing agreement, support and SLA definitions.
- [ ] Prepare sales demo scenario with clearly marked demo records.
- [ ] Capture honest product screenshots and a short demo walkthrough.

## Definition of release-ready

A release is ready only when its code checks pass, relevant QA items are completed, database changes are reviewed, security checks are clean or documented, and the change does not compromise tenant data or existing workflows. CI static checks are useful but do not replace end-to-end testing or independent security review.
