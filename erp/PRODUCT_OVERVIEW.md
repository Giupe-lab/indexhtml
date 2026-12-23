# ORVEX ERP — Product overview

**Product:** ORVEX ERP — Enterprise Management Platform  
**Current Codester price:** USD 22 (unchanged)  
**Product type:** self-hosted source-code package with a separate public demo  
**Application:** https://giupe-lab.github.io/indexhtml/erp/app.html  
**Product presentation:** https://giupe-lab.github.io/indexhtml/erp/  
**Interactive demo:** https://giupe-lab.github.io/indexhtml/erp/demo.html  
**Codester:** https://www.codester.com/items/78839/orvex-erp-enterprise-management-platform?ref=giuseppedattilo

## Positioning

ORVEX is a modular business-operations foundation for companies that want customer management, sales, procurement, inventory, operational finance, projects, HR requests and documents in one workspace.

It is not designed around one mandatory payment provider or one company's internal preferences. The standard product provides the listed workflows; external integrations and company-specific processes should be scoped only when a buyer has a real requirement.

## Included capabilities

| Area | Available capabilities |
|---|---|
| Dashboard | Workspace KPIs, operational summaries, recent records and six-month income/expense view |
| CRM | Customers, contacts and commercial opportunities with pipeline stages |
| Sales | Quotations, quote lines, accepted-quote conversion, sales orders, order lines and stock-checked fulfilment |
| Procurement | Supplier records, purchase orders, order lines, partial and complete goods receiving |
| Inventory | Product catalogue, warehouses, stock balances, receipts, issues, adjustments, ledger and low-stock reporting |
| Operational finance | Income/expense movements, operational invoice records, payment tracking and reconciliation entries |
| Analytics | Date-filtered sales, posted finance movements, purchases, open pipeline and low-stock reports; CSV export |
| Data tools | Search, 25-row UI pagination, API range loading in batches, CSV import preview/validation and export |
| CSV import | Customers, suppliers, products, projects and departments; duplicate checks and tenant-scoped batch writes |
| Projects | Project and task records |
| HR | Departments, employee records, account linking and employee leave/permission requests |
| Approvals | Manager/reviewer decisions, requester notifications and audit history |
| Documents | Private workspace storage, metadata and time-limited signed downloads |
| Administration | Multiple workspaces, member roles, email-bound expiring invitations, company profile, notifications and audit history |

## Connected workflows

1. **Sales:** customer → opportunity → quotation → accepted quotation → sales order → stock-checked fulfilment.
2. **Procurement:** supplier → purchase order → partial/full receiving → stock ledger and warehouse balance.
3. **Finance:** fulfilled orders can generate an operational draft income record; Finance can review invoice records and register payments.
4. **HR:** employee profile linked to a workspace account → leave request → authorized review → audit event and notification.
5. **Data operations:** CSV template → preview and validation → tenant-scoped import → reporting and CSV export.

## Customer-specific setup

The buyer installs and operates their own copy. Required setup includes:

- A dedicated Supabase project and a static HTTPS host.
- The buyer's own Supabase project URL and publishable key in the frontend.
- Authentication redirect URLs and working email delivery/SMTP for invitations and account recovery.
- Workspace setup, member roles and initial business data.
- Backup, restore, monitoring and operational procedures before production onboarding.

The source package includes installation and user guides, SQL migrations and a QA checklist. The public demo is a separate simulation with fictional data and does not connect to a buyer's backend.

## Optional integrations and customization

ORVEX does not require Stripe or any payment gateway to operate its standard CRM, sales, procurement, inventory, projects, HR or operational-finance modules.

Stripe, other payment gateways, accounting exports, e-commerce connectors, email providers, external CRMs, logistics APIs and customer-specific automations are **not represented as included features** unless separately implemented and tested for the relevant customer. Each integration should have a written scope, provider/account requirements, security review, acceptance criteria and separate estimate.

## Not included in the current standard build

- Stripe checkout, payment-gateway processing or SaaS subscription billing.
- Italian electronic invoicing (SDI/XML), statutory invoice numbering or certified tax/accounting compliance.
- Full double-entry statutory accounting, VAT/tax returns or accountant-certified reports.
- Payroll, attendance clocking, contractual leave-balance calculation or collective-agreement rules.
- POS, fixed-asset accounting or customer self-service portal.
- Any external connector not explicitly documented above.

The finance and invoice features are operational records and payment tracking only. They are not certified accounting or electronic-invoicing software.

## Security and verification status

The connected Supabase project was checked on 20 December 2026 and reported `ACTIVE_HEALTHY`. The live database catalogue review found 31 public application tables with RLS enabled, 118 policies, no broad unconditional table policies and no direct anonymous table grants. Database-level tenant-isolation regression tests are documented in `QA_CHECKLIST.md`.

Automated CI checks validate JavaScript syntax, static product guards, package creation and fresh-database migration application. These controls do not replace full browser/API end-to-end testing with separate accounts, a backup-restore drill, independent penetration testing or legal/GDPR review. The release is not certified for unrestricted production onboarding.

## Customer-first product rule

Do not add an integration merely because it is popular. Start from the buyer's process:

1. Identify the user's role and the business problem.
2. Map the existing process and the desired result.
3. Check whether a current ORVEX workflow already solves it.
4. If not, define a modular extension without making it mandatory for other customers.
5. Specify data access, permissions, audit trail, failure handling and rollback.
6. Implement and test against acceptance criteria before describing it as available.

**Commercial positioning:** keep the current Codester price at USD 22. Increase perceived value through reliable workflows, clear documentation, transparent scope and separately scoped implementation services.
