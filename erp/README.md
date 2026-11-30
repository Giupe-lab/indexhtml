# ORVEX ERP — Enterprise Management Platform

ORVEX is a multi-tenant ERP showcase product in the NEXORA portfolio.

## Implemented application
- Responsive enterprise dashboard with dark navy / indigo / green design system.
- Supabase Auth email/password registration and sign-in, plus first-workspace creation.
- Tenant-scoped CRM: customers and sales opportunities.
- Finance register with income/expense tracking and customer/supplier links.
- Sales documents: quotes, customer orders and invoices, including editable product/service lines, quantities, unit prices, VAT rates and automatic document totals.
- Invoice payment register with database automation for paid / partially paid / overdue status and amount-paid totals.
- Inventory: product catalog, suppliers, warehouses, stock movements and purchase orders with product lines.
- Database stock automation: receipts increase stock, issues reduce stock, and an adjustment sets the counted on-hand balance; warehouse and product totals are recalculated.
- Projects and tasks; HR departments and employee directory.
- Company profile settings (legal name, tax/VAT identifiers, PEC, contacts, address, currency and timezone).
- Organization-level Row Level Security and role-aware database policies on tenant tables.

## Architecture
- `index.html`: application shell and design system.
- `app.js`: browser application, Supabase client, authentication and module workflows.
- `database/schema.sql`: initial schema reference.
- `database/migrations/`: database hardening and tenant policy migrations.
- Dedicated Supabase project: `gumdmiqarhbcsjqhimei` (Europe / Ireland).

## Security and production readiness
- The browser uses only the Supabase publishable key; no service-role key is embedded in client code.
- RLS is enabled on all public tenant tables. Role checks are enforced by database policies for sensitive workflows.
- Finance is an operational register, not certified accounting, tax advice or Italian electronic invoicing (SDI).
- Before commercial production with customer data, still complete real browser end-to-end testing (registration, tenant isolation, every CRUD workflow, document lifecycle and mobile), implement secure user invitations and document storage/download, add automated audit events and backups/restore verification, and complete privacy/GDPR and legal review.
- Supabase Auth leaked-password protection is currently disabled and must be enabled in the Supabase Auth password-security settings before external customer onboarding.
- Confirm the GitHub Pages publishing branch and configure Supabase Auth redirect URLs for the final public domain before launch.

## Development
Open `index.html` through the configured GitHub Pages URL. The Supabase JS dependency is pinned to version 2.49.1.
