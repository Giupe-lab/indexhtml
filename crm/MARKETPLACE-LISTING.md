# KLYRO CRM — Marketplace Listing Copy

## Product title
KLYRO CRM — Cloud Customer Management Dashboard (HTML, CSS, JavaScript, Supabase)

## Short description
Cloud CRM for contacts, sales pipeline and follow-ups, powered by your own Supabase project. Responsive HTML, CSS and JavaScript.

## Recommended Codester category
Scripts & Code → JavaScript

Suggested file types: HTML, CSS, JavaScript and SQL.

## Live demo
https://giupe-lab.github.io/indexhtml/crm/demo.html

The public demo uses fictional sample records stored only in the current browser. It is separate from the cloud application.

## Full description
KLYRO CRM brings everyday customer workflows into one clean interface. Manage a contact directory, track opportunities through a simple sales pipeline, create follow-up tasks and review recent activity from a responsive dashboard.

Version 1.1.0 adds account authentication and cloud synchronization through the buyer's own Supabase project. After installation, the buyer registers an account, creates a private workspace and can access the same CRM data from another browser or device by signing in with the same account.

### Main features
- Email/password account registration and sign-in.
- Private workspace creation.
- Cloud-synchronized contacts and customer details.
- Sales stages: Lead, Qualified, Proposal, Won and Lost.
- Opportunity values and pipeline summaries.
- Follow-up task list with due dates and completion tracking.
- Recent activity feed.
- Contact search, create, edit and delete.
- CSV export for contacts.
- JSON backup download.
- Responsive desktop, tablet and mobile layout.
- Separate interactive demo with fictional sample records.
- HTML5, CSS3 and vanilla JavaScript; no build tools required.

### Cloud and hosting model
KLYRO is a self-hosted source product, not a hosted SaaS subscription. Each buyer creates and owns their own Supabase project, runs the included SQL migration, and configures the project's URL and Publishable key in the application.

CRM records are stored in the buyer's Supabase database and protected by Row Level Security. NEXORA does not host or access the buyer's data. Hosting, Supabase usage, email delivery, backups and any provider charges are the buyer's responsibility.

Version 1.1.0 provides one private owner workspace per account. Team invitations and multi-user role management are not included.

### Technical details
- HTML5, CSS3 and vanilla JavaScript.
- Supabase Auth for email/password authentication.
- Supabase Postgres with Row Level Security.
- Uses the buyer's Publishable key only; no service-role key in the browser.
- No server-side build step or package installation required.
- Works on current Chrome, Edge, Firefox and Safari.

### Installation
1. Create a Supabase project in your own account.
2. Run `supabase/migrations/20261210131803_klyro_cloud_setup.sql` in the Supabase SQL Editor.
3. Add your Project URL and Publishable key to `app.js`.
4. Deploy `index.html` and `app.js` to an HTTPS static host.
5. Register, verify your email if requested, sign in and create your workspace.

See `INSTALLATION_GUIDE.md` for full instructions.

### Package contents
- `index.html` — cloud application interface.
- `app.js` — Supabase authentication and CRM workflows.
- `demo.html` — public sample-data demo.
- `supabase/migrations/` — database schema and RLS policies.
- `README.md`, `INSTALLATION_GUIDE.md`, `CHANGELOG.md`.

### Important scope notes
- This is not a NEXORA-hosted cloud service; the buyer supplies and controls the Supabase project.
- A Supabase account and HTTPS hosting are required for cloud operation.
- Provider quotas, email delivery, hosting and any usage charges are not included.
- Team invitations and multi-user roles are not included in v1.1.0.

### Included sample data
All sample contacts, opportunities and activity entries in `demo.html` are fictional.

## Suggested tags
CRM, cloud CRM, customer management, sales pipeline, contact manager, dashboard, HTML, CSS, JavaScript, Supabase, responsive, lead management, task manager

## Preview URL for marketplace reviewers
https://giupe-lab.github.io/indexhtml/crm/demo.html
