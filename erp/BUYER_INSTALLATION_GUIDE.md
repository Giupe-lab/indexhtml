# ORVEX ERP — Buyer Installation Guide

Version: 1.0  
Product: ORVEX ERP — Enterprise Management Platform

This guide is written for the person responsible for deploying ORVEX. ORVEX is a self-hosted web application source project, not a hosted subscription. The buyer supplies and controls the hosting and Supabase backend.

## Product page

Purchase ORVEX ERP and access product updates through its official Codester page: https://www.codester.com/items/78839/orvex-erp-enterprise-management-platform?ref=giuseppedattilo

## 1. What you receive

The complete ORVEX source project, including:

- Frontend application (HTML, CSS and JavaScript).
- Public interactive demo with fictional sample data.
- Supabase SQL schema migrations in timestamp order.
- This installation guide and the user guide.
- QA checklist and deployment notes.

The public demo is a separate read-only showcase. It does not connect to your database and does not contain customer data.

## 2. Important requirements

You need:

- A Supabase account and a new, dedicated Supabase project.
- A static HTTPS web host (for example, your own web server or static hosting provider).
- Basic familiarity with copying SQL into the Supabase SQL Editor and editing a JavaScript configuration line.
- Access to configure Supabase Authentication and email delivery.

The frontend uses Supabase JS 2.49.1 from the esm.sh CDN. An internet connection is required when the application loads.

**Do not use the seller's demo/backend project for your business data.** Create your own Supabase project. Never share a Supabase secret/service-role key with the browser or place it in frontend files.

## 3. Create your Supabase backend

1. Sign in to Supabase and create a new project dedicated to this ORVEX installation.
2. Choose a region appropriate for your users and your data-residency requirements.
3. Save the database password securely.
4. Wait until the project is fully provisioned.
5. Open **Project Settings → API** (or the API keys section in the current dashboard).
6. Copy the Project URL and the **publishable** key. Do not copy the secret/service-role key.

## 4. Apply the database migrations

The buyer package contains 38 ordered SQL migration files in `database/migrations/`. Apply every file in the exact order shown in `database/migrations/README.md` inside the buyer package, including the final tenant-security migration `20261128_tenant_hardening.sql`.

1. Open the new project's **SQL Editor**.
2. Open the first migration file in the source package.
3. Copy its complete contents into a new SQL query and run it.
4. Continue with every migration in the exact order listed in `database/migrations/README.md`.
5. Wait for each migration to finish successfully before running the next one.
6. If any migration fails, stop. Do not skip it or continue with later files. Save the full error message and resolve the cause before proceeding.

**Fresh project only:** these migrations are intended for a new, empty Supabase project. Do not run them against an existing application database. Do not run `database/schema.sql` in addition to the timestamped migrations; it is a historical bootstrap reference, not the current complete schema.

After the migrations finish, review the Supabase Database and Storage sections. The migrations create the application schema, security policies and private document-storage configuration.

## 5. Connect the frontend to your project

1. Open `app.js` in a code editor.
2. Find the `createClient(...)` initialization near the top of the file.
3. Replace `YOUR_SUPABASE_PROJECT_URL` with your own Supabase Project URL.
4. Replace `YOUR_SUPABASE_PUBLISHABLE_KEY` with your own Supabase **publishable** key.
5. Save the file.

The browser configuration must contain only the Project URL and publishable key. **Never paste a secret/service-role key into `app.js`, HTML, JavaScript, or any file served to visitors.**

The buyer package is delivered with these two placeholders and does not contain the seller's Supabase project credentials. Before publishing, confirm that neither placeholder remains in `app.js`.

## 6. Configure Authentication

In your Supabase dashboard:

1. Open **Authentication → URL Configuration**.
2. Set the Site URL to the final HTTPS URL where you will host ORVEX.
3. Add the exact application URL and any required password-recovery or invitation redirect URLs to the allowed redirect URLs.
4. Open **Authentication → Providers** and confirm that Email authentication is enabled.
5. Configure a production SMTP provider before inviting real users. The default/test email service is not suitable for dependable customer delivery.
6. Test sign-up, email confirmation, sign-in, password recovery, sign-out and invitation acceptance using test inboxes.
7. In **Authentication → Security and Protection**, enable leaked-password protection when your Supabase plan supports it (Pro and above). Also enforce a strong minimum password length and complexity; enable MFA where appropriate. The buyer's Supabase plan determines which Auth protections are available.

Do not open registration to the public until the email and account flows have been verified.

## 7. Publish the frontend

1. Upload the ORVEX application files to your HTTPS static host, preserving the folder structure.
2. Keep `app.js`, `index.html`, `demo.html` and their referenced assets together.
3. Do not expose SQL backups, private keys, service-role credentials or database passwords in the public web root.
4. Open the application URL and verify that the sign-in page loads without browser-console errors.
5. Use the separate demo URL to inspect the fictional read-only showcase.

The demo is not the live application. The live application requires your own configured Supabase project.

## 8. First login and workspace setup

1. Register the first owner account using the configured email flow.
2. Confirm the email and sign in.
3. Create the first company workspace when prompted.
4. Check the company profile and default warehouse.
5. Add a second test user and invite them with a restricted role.
6. Confirm that each user sees only the workspace and functions allowed by their role.

Keep the first owner account secure. Do not share its credentials.

### Optional: assign the Platform Owner

The Platform Owner is a separate, optional global identity. It is not required to operate a normal company workspace; the first workspace creator is already its workspace owner.

If you want the Platform Owner console, first register and confirm the account that should own this ORVEX installation. Then, from the Supabase SQL Editor for **your own project**, run the following query after replacing the email address with that account's exact email:

```sql
insert into private.platform_owners (user_id, granted_by)
select id, 'buyer_initial_owner'
from auth.users
where lower(email) = lower('owner@example.com')
on conflict (user_id) do nothing;
```

Before running it, confirm that the query identifies exactly one registered account. If it identifies no account, finish registration and email confirmation first. Do not grant this identity to ordinary workspace users. Sign out and back in after the assignment; the Platform Owner console should then appear. Do not attempt to assign this role through the browser or by changing a workspace role.

## 9. Verify the installation before using real data

Complete the manual tests in `QA_CHECKLIST.md`, especially:

- Sign-up, email confirmation and password recovery.
- Workspace creation and switching.
- CRM customer and opportunity creation.
- Quote → accepted quote → sales order workflow.
- Purchase order receiving and stock movement.
- Operational invoice and payment workflow.
- Document upload and private download.
- Invitations, role restrictions and cross-workspace access denial.
- Desktop and mobile browser checks.

Use fictional test records first. Verify both successful actions and rejected unauthorized actions. Do not import sensitive company data until the tests and your security review are complete.

## 10. Scope and limitations — read before production use

- Finance and invoice screens provide operational records and payment tracking. They are **not** certified accounting software and do not implement Italian SDI electronic invoicing, XML transmission, statutory invoice numbering, tax compliance or legally compliant retention.
- No subscription billing or payment gateway for your customers is included.
- You are responsible for hosting, Supabase costs, SMTP, backups, monitoring, privacy notices, data-processing agreements, retention/deletion procedures and legal compliance.
- A complete independent security review and live multi-user end-to-end test are required before production onboarding.
- The source includes a QA checklist; checked automated/database tests do not mean every browser workflow has been tested.

Do not use this build for sensitive production company records until the installation, security, legal and operational checks have been completed.

## 11. Troubleshooting

**The app cannot connect to Supabase**  
Check the Project URL and publishable key in `app.js`, browser network access, and the Supabase project status.

**Sign-up works but confirmation or recovery emails do not arrive**  
Check SMTP configuration, sender verification, spam folders, Site URL and allowed redirect URLs.

**A database query reports that a table or function is missing**  
Stop and compare the migration history with the ordered list. A migration may have been skipped or failed.

**A user cannot see a module or record**  
Check the user's workspace membership and role. Do not solve access problems by disabling RLS or granting broad table access.

**A document cannot be downloaded**  
Check that the private Storage bucket and organization-folder policies were created by the migrations and that the signed URL has not expired.

## 12. Updates and support

Keep a backup before applying future database migrations. Read the release notes and migration instructions for every update. Never apply a migration to an existing database without reviewing its impact and confirming a backup.

For product questions or reproducible defects, contact the author through the ORVEX item support section on Codester. Include the ORVEX version, browser, steps to reproduce and the exact error message. Never send passwords, secret keys, service-role keys, personal customer data or database exports in a support message.
