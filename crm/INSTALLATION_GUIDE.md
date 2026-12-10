# KLYRO CRM — Buyer Installation Guide

Version: 1.1.0  
Product: KLYRO CRM — Cloud Customer Management

KLYRO is a self-hosted web application. It is not a NEXORA-hosted SaaS service. The buyer creates and controls the Supabase project where account and CRM data are stored.

## 1. What you receive

- `index.html` — cloud-enabled CRM application
- `app.js` — authentication, workspace, contacts, pipeline and task workflows
- `demo.html` — separate interactive preview with fictional sample data
- `supabase/migrations/20261210131803_klyro_cloud_setup.sql` — database schema, grants and Row Level Security policies
- `README.md` and `CHANGELOG.md`

## 2. Requirements

- A Supabase account and a project that you own.
- Static HTTPS hosting for the KLYRO files (or a local web server for testing).
- An email address for account registration.
- A modern browser.

A Supabase free plan may be sufficient for light use, subject to the provider's current quotas and policies. Hosting, Supabase usage, email delivery and any provider charges are the buyer's responsibility and are not included in the product price.

## 3. Create your Supabase project

1. Sign in to Supabase and create a new project in your own organization.
2. Wait until the project status is healthy.
3. Open **Project Settings → API**.
4. Copy the **Project URL** and the **Publishable key**.
5. Do not copy or use the secret key or legacy service-role key in the browser.

## 4. Create the KLYRO database

1. Open the project's **SQL Editor**.
2. Open the included file `supabase/migrations/20261210131803_klyro_cloud_setup.sql`.
3. Copy the complete SQL file into a new SQL query and run it once.
4. Confirm the query completes successfully. The migration creates five KLYRO tables and enables RLS on each one.

The migration is intended for a new KLYRO installation in the buyer's Supabase project. Do not run it repeatedly or against an existing KLYRO database without reviewing the schema first.

## 5. Configure the application

Open `index.html` and find these two constants near the top of `app.js`:

```js
const SUPABASE_URL = 'YOUR_SUPABASE_PROJECT_URL';
const SUPABASE_PUBLISHABLE_KEY = 'YOUR_SUPABASE_PUBLISHABLE_KEY';
```

Replace the placeholders with your own Project URL and Publishable key. Keep the quotes. Never paste a secret or service-role key into this file.

## 6. Configure email authentication

1. In Supabase, open **Authentication → URL Configuration**.
2. Set the Site URL to the HTTPS address where you will host KLYRO.
3. Add that same address to the allowed Redirect URLs.
4. In **Authentication → Providers**, make sure Email authentication is enabled.
5. If email confirmations are enabled, complete the confirmation link before signing in. For production use, configure an appropriate SMTP provider in Supabase so account and password-reset emails are reliably delivered.

## 7. Publish KLYRO

Upload these items to your HTTPS static host, keeping the folder structure:

- `index.html`
- `app.js`
- `demo.html` (optional public preview)

Open the HTTPS address for `index.html`, create an account, verify the email if requested, sign in and create your workspace.

## 8. Use KLYRO across devices

Sign in with the same account on another browser or device. Contacts, opportunities, tasks and activity are loaded from your Supabase project and synchronized through the cloud. The data is not tied to the browser where it was entered.

The application currently provides one private owner workspace per account. Team invitations and multi-user role management are not included in version 1.1.0.

## 9. Backups and data ownership

- Use **Export CSV** to export contacts.
- Use **Download backup** to download a JSON copy of the workspace data.
- Keep backups in a secure location.
- You control the Supabase project, users, database backups, retention and deletion.
- NEXORA does not host or access your CRM records.

## 10. Security notes

- Row Level Security is enabled on all five exposed KLYRO tables.
- Policies restrict workspace, contact, task and activity records to the authenticated workspace owner.
- The browser uses only the buyer's Publishable key.
- Never expose a Supabase secret/service-role key in frontend code.
- Do not disable RLS on the KLYRO tables.

## 11. Demo

Open `demo.html` to explore the interface using fictional sample records. The demo stores its sample data in the current browser only and is separate from the cloud application. It does not connect to your Supabase project.

## Troubleshooting

- **Setup required message:** replace both Supabase placeholders in `app.js` and reload.
- **Invalid API key:** confirm that the Project URL and Publishable key belong to the same Supabase project.
- **Email confirmation or reset link does not return to KLYRO:** check the Supabase Site URL and allowed Redirect URLs.
- **Table or function not found:** run the complete SQL migration in the correct Supabase project.
- **Data does not appear on another device:** confirm that you are signing in with the same account and that both installations use the same Supabase project URL.
