# ORVEX ERP — Enterprise Management Platform

ORVEX is a multi-tenant ERP web application for business operations. This package contains the public product landing page, interactive demo, authenticated application frontend, and Supabase database migrations.

## Included
- `index.html` — public product landing page
- `demo.html` — interactive demo using fictional sample data; no production writes
- `app.html` and `app.js` — authenticated ERP application
- `database/migrations/` — ordered Supabase SQL migrations and migration notes

## Technology
Static HTML/CSS/JavaScript frontend, Supabase Auth, PostgreSQL, Row Level Security (RLS), and Supabase Storage.

## Important setup before use
This package has been sanitized for redistribution. The Supabase project URL and publishable key in `app.js` are placeholders. Create your own Supabase project and replace:
- `https://YOUR_PROJECT_REF.supabase.co`
- `YOUR_SUPABASE_PUBLISHABLE_KEY`

Never place a Supabase service-role or secret key in browser code.

Apply the SQL files in `database/migrations/` to a new Supabase project in ascending filename order. Do not apply them blindly to an existing database. Back up any database before schema changes and test RLS and tenant isolation before production use.

The migration `20261129113620_platform_owner_identity.sql` contains the placeholder `REPLACE_WITH_YOUR_AUTH_USER_UUID`. After creating the initial Auth user in your own Supabase project, replace that placeholder with that user's UUID before applying the migration. This grants the initial Platform Owner identity in that new project.

In Supabase Authentication, configure the site URL and allowed redirect URLs for your own deployment domain. Review email confirmation, SMTP, storage settings, and security options before onboarding users.

## Run locally
Serve this folder with a local static web server (do not rely on opening the authenticated app as a file URL). The public landing page and demo can be viewed separately. The authenticated application requires the configured Supabase project.

## Demo data and limitations
The public demo is a separate, interactive showcase with fictional company data. It is not connected to a production database. The operational application requires your own Supabase setup and migrations.

## Security
RLS and tenant-scoped policies are included in the migrations. Security must still be reviewed in the buyer's own Supabase environment. Enable leaked-password protection and configure authentication policies before commercial use. Do not publish real customer, employee, financial, or other personal data.

## Package note
This is the ORVEX ERP source package. It is not the separate Northstar starter dashboard.