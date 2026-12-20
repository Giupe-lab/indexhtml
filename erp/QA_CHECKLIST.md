# ORVEX ERP — QA and release checklist

This checklist is the required manual acceptance suite before external customer onboarding. Static and database-level regression checks have passed for the current development project, but the live browser/API acceptance suite on a clean buyer installation is not yet certified.

## 0A. Automated checks

- [x] Public interactive demo created as a separate read-only page; all metrics and sample entities are explicitly fictional and do not touch tenant data.
- [x] 2026-12-20: after Supabase project restoration, the user confirmed the live application opens, authentication works and the application was manually checked successfully. This confirms the recovery/login path only; it does not mark the remaining role, invitation, storage or cross-tenant browser tests complete.
- [x] Public product landing page added with module overview, SEO/social metadata and links to demo and app; automated smoke check verifies the landing links.
- [x] Customer-first product presentation expanded with verified module workflows, buyer setup requirements, optional-integration policy, explicit exclusions (including Stripe/SDI/payroll/POS), and unchanged $21 Codester price; smoke checks guard the disclosures and keep the legacy landing route synchronized.
- [x] 2026-12-20: authenticated app navigation destinations have explicit accessible names; module search and notifications have labels; toast feedback uses a polite live status region. Static smoke checks guard these controls.
- [x] Demo entry point linked from the sign-in screen; static smoke check verifies the disclosure.
- [x] Approval-request reads require active organization membership, including when the requester is reading their own request; migration is applied and guarded by CI.
- [x] Anonymous and inherited PUBLIC EXECUTE revoked from all existing public-schema functions; authenticated grants remain intact.
- [x] Default privileges prevent future public-schema functions created by `postgres` from inheriting PUBLIC EXECUTE.
- [ ] Review grants/default ACLs for any future Supabase-managed objects created by `supabase_admin` (its defaults are not modifiable by the current migration role).

- [x] GitHub Actions ORVEX checks completed successfully on 20 December 2026 (run 276; syntax, smoke checks, buyer package build and fresh-database migration test).
- [x] Navigation-to-section consistency passes.
- [x] Platform Owner gate and route guard checks pass.
- [x] Migration identity and least-privilege checks pass.
- [x] Confirmed `anon` has no direct privileges on public tables or sequences; authenticated role grants remain intact.
- [x] Future public RPC functions created by the `postgres` migration owner do not inherit anonymous EXECUTE.
- [x] No obvious privileged credentials are detected in client code.
- [x] The workflow is documented as a static gate only, not an E2E/security certification.
- [x] Catalogue audit: all 31 public tables have RLS enabled and at least one policy; private document storage has authenticated organization-scoped policies.
- [x] Rolled-back RLS test under the `authenticated` role: the active workspace member could read a tenant fixture; a non-member UUID could neither read nor insert into that tenant.
- [x] Rolled-back approval-policy regression test: after removing the requester’s workspace membership inside the test transaction, their own approval request was no longer visible.
- [x] Two-workspace RLS policy test (2026-11-29): two separately registered Auth users and their distinct workspaces were confirmed in Supabase; under the `authenticated` database role with each user's real JWT subject set in a rolled-back SQL test, each identity read its own customer fixture and could not read the other tenant's fixture; a cross-tenant customer INSERT was rejected by RLS; no test rows remained afterward.
- [x] Extended two-workspace RLS regression (2026-12-10): under the authenticated database role, the first workspace owner could not read, update or delete the second workspace's customer; a cross-tenant INSERT was rejected by RLS; the second workspace owner could read and update its own customer. Update tests were rolled back.
- [x] Private Storage policy regression (2026-12-10): a temporary object-metadata probe under the private `orvex-documents` bucket was visible to its own workspace member and invisible to the other workspace member; the probe was removed through the Storage lifecycle cleanup function. This validates SQL RLS visibility, not a full browser upload/download.
- [x] Re-audited all 31 public tables: RLS enabled and policies present; all four Storage policies for `orvex-documents` target `authenticated` and require organization membership based on the first folder segment.
- [x] Added the composite index `employee_leave_org_employee_fk_idx` for the HR employee/workspace foreign key; verified its presence on the live database and added a fresh-install CI assertion.
- [x] Re-audited business RPC grants: relevant public RPC wrappers have no anonymous EXECUTE and retain authenticated EXECUTE.

**Test boundary:** the two-workspace check above exercises database RLS with the two real Auth user IDs, but it is not yet a full browser/Data API test using each account's live access token. Cross-tenant update/delete and Storage-object access still require end-to-end verification.

The database catalogue review is not a substitute for live cross-tenant read/write tests using separate authenticated accounts.

## 0. Platform Owner access

- [ ] Sign in with the designated Nexora owner account and verify the Platform Owner console appears.
- [ ] Verify the console owner identity matches the authenticated account and is separate from the workspace role label.
- [ ] Sign in with a non-owner account and verify the Platform Owner console remains hidden and direct navigation is denied.
- [ ] Verify authenticated users can only read their own `private.platform_owners` row (if any), cannot INSERT/UPDATE/DELETE, and anonymous users cannot execute the owner-check RPC.
- [ ] Verify the owner-check RPC returns only a boolean and cannot grant or modify owner membership.
- [ ] Confirm platform-wide administrative actions remain disabled until individually secured server-side.

## 1. Authentication and workspace setup

- [ ] Register a new account and complete email confirmation.
- [ ] Sign in, create a workspace, and verify that the default warehouse and company settings are created.
- [x] Rolled-back authenticated onboarding regression (2026-12-10): `create_organization()` created the workspace, owner membership, default warehouse and EUR/Europe-Rome company settings under the authenticated role; all fixture changes were rolled back.
- [ ] Sign out and sign back in.
- [ ] Request a password reset, follow the email link, and set a new password.
- [ ] Create a second workspace and switch between workspaces.
- [ ] Verify that a user with no membership cannot read workspace data.

## 2A. Data import, pagination and reporting

- [ ] Verify module lists show 25 records per page and previous/next navigation preserves the active search.
- [ ] Verify lists with more than 1,000 records load completely across Supabase range pages.
- [ ] Export a CSV and confirm all records are included, not only the visible page.
- [ ] Download each supported CSV template and import valid customer, supplier, product, project and department rows.
- [ ] Verify quoted commas/semicolons, escaped quotes, UTF-8 text and multiline CSV cells.
- [ ] Export then re-import a supported module CSV and verify numeric, date, boolean and enum values round-trip without display-format corruption.
- [ ] Verify missing required columns, invalid email, impossible dates, invalid enum values and malformed CSV are rejected before writes.
- [ ] Verify duplicate customer email, product SKU and supplier tax ID rows are skipped.
- [ ] Verify CSV imports cannot write outside the active organization and cannot set IDs or organization IDs from the uploaded file.
- [ ] Verify report date filters, sales totals, posted income/expense category totals, purchase totals and low-stock threshold results against known fixtures.
- [ ] Verify finance report sections respect role permissions and clearly report unavailable data.

## 2B. HR leave requests

- [x] Add tenant-scoped employee leave request storage with RLS and authenticated read policies.
- [x] Add server-side submission RPC that derives the employee and organization from the signed-in account; clients cannot choose employee IDs or approval status.
- [x] Add reviewer RPC restricted to owner/admin/manager/HR roles, with audit history and requester notification.
- [x] Add requester cancellation RPC for pending requests only.
- [x] Add HR and workflow UI for request submission, review and cancellation.
- [x] Add an HR-only account-link action that resolves an existing workspace member by exact email through a role-checked RPC and records the link in the audit log.
- [ ] Link at least one active employee profile to each test account using the HR **Collega account** action.
- [ ] Verify an employee can submit and view only their own request.
- [ ] Verify HR/manager can view and decide requests in the same workspace.
- [ ] Verify a user from a second workspace cannot read or review the request.
- [ ] Verify rejected, approved and cancelled requests cannot be decided or cancelled again.
- [ ] Verify overlapping pending/approved date ranges are rejected, including concurrent submissions.
- [ ] Verify audit entries and notifications are generated for each transition.

## 2. CRM, quotes and sales orders

- [ ] Create a customer and an opportunity.
- [ ] Create a quote and add at least two quote lines with different tax rates.
- [ ] Verify that subtotal, tax and total recalculate when lines are added, edited, moved or deleted.
- [ ] Mark the quote accepted and convert it into a sales order.
- [ ] Verify that the order contains the copied detail lines and that the same quote cannot be converted twice.
- [ ] Confirm the order; verify that its detail lines are now locked.
- [ ] Fulfil the order from a warehouse and verify that product stock decreases atomically.
- [ ] Verify in the browser that each stock issue records the product cost price, not the sales-line selling price.
- [x] Rolled-back database regression test: product cost €4 vs selling price €20; receipt of 10 and fulfilment of 2 recorded issue cost €4, left stock 8 and marked the order fulfilled; all fixture rows were rolled back.
- [ ] Verify that a draft income entry is created and that a second fulfilment attempt is rejected.

## 3. Procurement and inventory

- [ ] Create a supplier, product and purchase order.
- [ ] Add purchase order lines and verify calculated totals.
- [ ] Submit the purchase order and verify that its lines become locked.
- [ ] Receive part of an order; verify warehouse stock and partially-received status.
- [ ] Receive the remaining quantity; verify received status.
- [ ] Attempt to receive more than the outstanding quantity and verify rejection.
- [ ] Attempt to issue more stock than available and verify rejection.
- [ ] Verify that direct writes to stock balances and stock movements are denied.

## 4. Invoices and payments

- [ ] Generate an operational invoice from a fulfilled sales order.
- [ ] Verify copied invoice lines and totals.
- [ ] Issue the invoice as a Finance user.
- [ ] Record a partial payment and verify the outstanding balance and partially-paid status.
- [ ] Record the final payment and verify paid status and a posted income movement.
- [ ] Verify that invoice lines and payment records cannot be directly changed or deleted.
- [ ] Verify that sales users cannot issue invoices or record payments.

**Legal boundary:** invoice workflows are operational records only. Do not treat them as Italian electronic invoices or statutory accounting documents until SDI/XML, numbering, retention and tax compliance are separately implemented and reviewed.

## 5. Approvals, documents and notifications

- [ ] Submit an approval request and approve it as an authorized manager.
- [ ] Repeat with a rejected request and a decision note.
- [ ] Verify that the requester receives a notification.
- [ ] Upload a supported file, download it through a signed URL and verify that the bucket is private.
- [ ] Verify that a user from another organization cannot read the document or object path.

## 6. Members and authorization

- [ ] Invite a new email address and verify the invitation link expires after seven days.
- [ ] Attempt to accept the invite using a different email and verify rejection.
- [ ] Accept using the invited email and verify the assigned role.
- [ ] Verify that an admin cannot grant admin/owner privileges or remove another admin/owner.
- [ ] Verify that the last owner cannot be demoted or removed.
- [ ] Test every role against the expected navigation and database permissions.
- [ ] Attempt cross-tenant reads, inserts, updates and deletes using IDs from a different organization; every attempt must fail or return no rows.

## 7. Data integrity and resilience

- [ ] Attempt to change order, purchase-order and approval statuses directly through the Data API; verify the database rejects invalid transitions.
- [ ] Attempt to delete posted finance movements, fulfilled orders and received purchase orders; verify rejection.
- [ ] Verify audit entries for create/update/delete actions.
- [ ] Test concurrent stock issues against the same balance.
- [ ] Test empty, oversized and invalid form values.
- [ ] Test network interruption during each multi-step RPC and verify transaction rollback.
- [ ] Test on current Chrome, Edge, Firefox and Safari, desktop and mobile widths.
- [ ] Verify keyboard navigation, labels, focus states, contrast and screen-reader semantics.

## 8. Operational launch gates

- [ ] Configure production email delivery and verify all Auth redirect URLs, including invitation links and recovery links.
- [ ] Configure backups and complete a restore drill.
- [ ] Configure monitoring, alerting, error tracking and incident response.
- [ ] Complete GDPR/legal review and customer-facing documentation.
- [ ] Complete independent security review and penetration test.
- [ ] Decide hosting/domain, release and rollback procedures.
- [ ] Complete billing/licensing and customer support setup.
