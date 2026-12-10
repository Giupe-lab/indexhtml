# KLYRO CRM — Cloud Customer Management

**Public demo:** https://giupe-lab.github.io/indexhtml/crm/demo.html

KLYRO CRM is a responsive customer-management dashboard with cloud synchronization through a Supabase project owned and controlled by the buyer.

## Features
- Email/password account registration and sign-in
- A private workspace for each account
- Cloud-synchronized contacts, opportunities, follow-up tasks and activity
- Contact create, edit, delete and search
- Sales pipeline stages: Lead, Qualified, Proposal, Won and Lost
- Opportunity values and pipeline summaries
- Follow-up tasks with due dates and completion tracking
- Recent activity feed
- CSV export and JSON backup download
- Responsive desktop, tablet and mobile layout
- No framework build step required

## Cloud architecture
KLYRO is a self-hosted source product, not a NEXORA-hosted SaaS subscription. Each buyer creates and owns their own Supabase project, applies the included SQL migration, and enters their own project URL and publishable key in `index.html`.

The application uses Supabase Auth and Postgres Row Level Security. Records are stored in the buyer's own cloud database and are available across devices when the same account signs in. NEXORA does not host or access the buyer's customer data.

The included migration creates workspace, contact, task and activity tables, enables RLS, and restricts access to the authenticated workspace owner. The v1.1 release does not include team invitations or multi-user role management.

## Quick start
1. Create a Supabase project in your own account.
2. Run `supabase/migrations/20261210131803_klyro_cloud_setup.sql` in the Supabase SQL Editor.
3. Copy the project URL and publishable key into the two configuration placeholders in `index.html`.
4. Deploy the files to an HTTPS static host.
5. Register your account, verify your email if confirmations are enabled, sign in and create your workspace.

See [INSTALLATION_GUIDE.md](INSTALLATION_GUIDE.md) for the full setup.

## Demo
Open `demo.html` to explore a separate sample-data preview. Demo records are fictional and stored only in that browser. The demo does not connect to a buyer's Supabase project.

## Security and data
- The browser uses only the buyer's Supabase publishable key.
- Never put a Supabase secret or service-role key in the frontend.
- Row Level Security is enabled on every exposed application table.
- The buyer is responsible for their Supabase account, project settings, backups, retention and any usage charges imposed by their provider.
- The included sample data is fictional.

## Package contents
- `index.html` — cloud-enabled application
- `app.js` — authentication, workspace and data workflows
- `demo.html` — public local sample-data demo
- `supabase/migrations/` — database schema and RLS policies
- `INSTALLATION_GUIDE.md` — deployment and configuration instructions
- `CHANGELOG.md` — version history

## License
This source package is supplied for the buyer's permitted use under the marketplace license. Review the marketplace license before redistribution. Do not resell or redistribute the source as a standalone competing template unless your license explicitly allows it.
