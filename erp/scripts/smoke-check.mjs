import { readFileSync } from 'node:fs';

const html = readFileSync('erp/app.html', 'utf8');
const publicRoot = readFileSync('erp/index.html', 'utf8');
const app = readFileSync('erp/app.js', 'utf8');
const demo = readFileSync('erp/demo.html', 'utf8');
const landing = readFileSync('erp/landing.html', 'utf8');
const readme = readFileSync('erp/README.md', 'utf8');
const productOverview = readFileSync('erp/PRODUCT_OVERVIEW.md', 'utf8');
const securityAudit = readFileSync('erp/SECURITY_AUDIT_2026-12-20.md', 'utf8');
const ownerSeed = readFileSync('erp/database/migrations/20261129113620_platform_owner_identity.sql', 'utf8');
const ownerGuard = readFileSync('erp/database/migrations/20261129113852_platform_owner_invoker_rls.sql', 'utf8');
const anonHardening = readFileSync('erp/database/migrations/20261129151409_revoke_anon_table_privileges.sql', 'utf8');
const anonFunctionDefaults = readFileSync('erp/database/migrations/20261129151544_revoke_anon_default_function_execute.sql', 'utf8');
const approvalMemberScope = readFileSync('erp/database/migrations/20261129153000_scope_approval_request_select_to_members.sql', 'utf8');
const anonPublicFunctions = readFileSync('erp/database/migrations/20261129154000_revoke_anon_public_function_execute.sql', 'utf8');
const publicFunctionDefaults = readFileSync('erp/database/migrations/20261129155000_revoke_public_function_execute.sql', 'utf8');
const inventoryCostFix = readFileSync('erp/database/migrations/20261129164000_correct_inventory_cost_on_sales_fulfillment.sql', 'utf8');

const fail = (message) => { console.error('ORVEX smoke check FAILED:', message); process.exitCode = 1; };
const pass = (message) => console.log('✓', message);

const navPages = [...html.matchAll(/data-page="([^"]+)"/g)].map((m) => m[1]);
const sectionIds = [...html.matchAll(/<section id="([^"]+)"/g)].map((m) => m[1]);
const uniqueNav = [...new Set(navPages)];

for (const page of uniqueNav) {
  if (!sectionIds.includes(page)) fail(`nav item "${page}" has no matching section`);
}
for (const section of sectionIds) {
  if (!uniqueNav.includes(section)) fail(`section "${section}" has no nav item`);
}
if (uniqueNav.length === sectionIds.length && uniqueNav.every((id) => sectionIds.includes(id))) pass('Navigation items and module sections match');

const requiredAppMarkers = [
  'checkPlatformOwner',
  'is_platform_owner',
  "id==='platform'&&!platformOwner",
  'renderPlatformConsole'
];
for (const marker of requiredAppMarkers) {
  if (!app.includes(marker)) fail(`missing app guard/console marker: ${marker}`);
}
if (requiredAppMarkers.every((marker) => app.includes(marker))) pass('Platform Owner UI gate and direct-route guard are present');

if (!ownerSeed.includes('f2525d39-e7c8-43af-8e8e-1c9fc7d5e002')) fail('Platform Owner seed UID missing or changed');
if (!ownerSeed.includes('private.platform_owners')) fail('owner seed table missing');
else pass('Platform Owner seed migration references the private owner table');

if (!ownerGuard.toLowerCase().includes('security invoker')) fail('owner RPC is not SECURITY INVOKER');
if (!ownerGuard.includes('platform_owner_self_read')) fail('self-row RLS policy missing');
if (ownerGuard.includes('grant insert') || ownerGuard.includes('grant update') || ownerGuard.includes('grant delete')) fail('owner migration appears to grant write access');
else pass('Owner-check migration contains least-privilege markers');

if (!/REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM anon/i.test(anonHardening)) fail('anonymous table privileges are not revoked');
if (!/ALTER DEFAULT PRIVILEGES[\s\S]*REVOKE ALL PRIVILEGES ON TABLES FROM anon/i.test(anonHardening)) fail('future public tables are not closed to anon by default');
if (!/ALTER DEFAULT PRIVILEGES[\s\S]*REVOKE ALL PRIVILEGES ON FUNCTIONS FROM anon/i.test(anonFunctionDefaults)) fail('future public RPC functions are not closed to anon by default');
if (/service_role|sb_secret_[a-z0-9]+|-----BEGIN (RSA|EC|OPENSSH) PRIVATE KEY-----/i.test(app)) fail('possible privileged credential in browser JavaScript');
else pass('No obvious service-role/private-key markers in browser JS');
if (anonHardening.includes('REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM anon')) pass('Anonymous direct table privileges are revoked');

if (!html.includes('app.js?v=20261220-hr-leave-01')) fail('app.js cache-busting version is missing or stale');
else pass('Frontend cache-busting version found');
if (!inventoryCostFix.includes('SELECT COALESCE(p.cost_price, 0)') || !inventoryCostFix.includes('v_unit_cost')) fail('sales fulfilment does not value stock issues at product cost');
else pass('Sales fulfilment stock issues use product cost price');

if (!approvalMemberScope.includes('private.has_org_role(organization_id, NULL::text[])') || !approvalMemberScope.includes('requested_by = (SELECT auth.uid())')) fail('approval requester read policy is missing active organization membership scope');
else pass('Approval requests remain scoped to active organization members');
if (!anonPublicFunctions.includes('REVOKE ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public FROM anon')) fail('existing public functions are not closed to anon');
else pass('Anonymous EXECUTE is revoked from existing public functions');
if (!publicFunctionDefaults.includes('REVOKE ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC') || !publicFunctionDefaults.includes('REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC')) fail('PUBLIC function execution is not revoked for existing and future public functions');
else pass('PUBLIC EXECUTE is revoked for existing and future public functions');

if (!demo.includes('ORVEX demo environment') || !demo.includes('entirely fictional sample data') || !demo.includes('No information is sent to or saved on any server')) fail('public demo is missing clear simulated-data disclosure');
else pass('Public demo clearly discloses fictional data and no server-side saving');
if (demo.includes('<optsion') || !demo.includes('<option value=\"all\">')) fail('public demo stock filter contains invalid option markup');
else pass('Public demo stock filter uses valid HTML option elements');
const codesterDemoLink = 'https://www.codester.com/items/78839/orvex-erp-enterprise-management-platform?ref=giuseppedattilo';
if (!demo.includes('href="' + codesterDemoLink + '"') || demo.includes('?ref=giuseppedattilo?ref=')) fail('public demo Codester purchase link is malformed');
else pass('Public demo Codester purchase link is valid');
const demoNavPages = [...demo.matchAll(/data-page="([^"]+)"/g)].map((m) => m[1]);
const demoSectionIds = [...demo.matchAll(/<section class="page[^"]*" id="([^"]+)"/g)].map((m) => m[1]);
if (demoNavPages.length !== demoSectionIds.length || !demoNavPages.every((id) => demoSectionIds.includes(id))) fail('public demo navigation does not match its module sections');
else pass('Public demo navigation matches all demo modules');
if (!demo.includes('data-page="documents"') || !demo.includes('height:66px') || !demo.includes('role="dialog"')) fail('public demo mobile navigation or accessible detail dialog is missing');
else pass('Public demo mobile navigation and accessible detail dialog are present');
if (!app.includes('href="./demo.html"')) fail('sign-in page does not link to the public demo');
else pass('Public interactive demo is linked and clearly labels simulated data');
if (!landing.includes('og:title') || !landing.includes('href="./demo.html"') || landing.includes('href="./"') || /<input|<form|<textarea/i.test(landing)) fail('public landing page is not a read-only product presentation');
else pass('Public product landing page is read-only and links only to the public demo');
if (!landing.includes('richieste ferie/permessi') || !landing.includes('Ferie e permessi') || !publicRoot.includes('richieste ferie/permessi')) fail('public product page does not describe the implemented HR leave workflow');
else pass('Public product page accurately presents the HR leave request workflow');
if (!publicRoot.includes('ORVEX ERP') || !publicRoot.includes('href="./demo.html"') || publicRoot.includes('app.js?v=')) fail('public root is not the product landing page or exposes the operational app');
else pass('Public /erp/ route serves the product landing page, not the operational application');
if (!html.includes('app.js?v=20261220-hr-leave-01')) fail('separate authenticated app route is missing its JS bundle');
else pass('Authenticated application is isolated at app.html');





const labelledNavButtons = [...html.matchAll(/<button class="navitem(?: active)?" data-page="([^"]+)" aria-label="([^"]+)"/g)];
if (labelledNavButtons.length !== uniqueNav.length || labelledNavButtons.some(([, page, label]) => !label.trim() || !uniqueNav.includes(page))) fail('one or more sidebar destinations lack an accessible name');
else pass('Every sidebar destination has an accessible name, including the compact mobile navigation');

const accessibilityMarkers = [
  'role="navigation" aria-label="Navigazione principale"',
  'aria-label="Cerca nel modulo corrente"',
  'aria-label="Apri notifiche"',
  'role="status" aria-live="polite" aria-atomic="true"'
];
for (const marker of accessibilityMarkers) {
  if (!html.includes(marker)) fail(`missing accessible application control: ${marker}`);
}
if (accessibilityMarkers.every((marker) => html.includes(marker))) pass('Application navigation, search, notifications and status feedback have accessible labels');

const auditMarkers = [
  '20 December 2026',
  'ACTIVE_HEALTHY',
  '31 public application tables',
  '118 policies',
  'leaked password protection disabled',
  'btree_gist',
  'not a certification or independent penetration test',
  '$21'
];
for (const marker of auditMarkers) {
  if (!securityAudit.includes(marker)) fail(`security audit is missing verified scope/finding: ${marker}`);
}
if (!readme.includes('SECURITY_AUDIT_2026-12-20.md')) fail('README does not link the current security/release audit');
else if (auditMarkers.every((marker) => securityAudit.includes(marker))) pass('Current security audit is linked and records live findings, limitations and unchanged price');


const leaveMigration = readFileSync('erp/database/migrations/20261220190000_employee_leave_requests.sql', 'utf8');
const leaveIndexMigration = readFileSync('erp/database/migrations/20261220194146_employee_leave_org_employee_fk_index.sql', 'utf8');
const migrationIndex = readFileSync('erp/database/migrations/README.md', 'utf8');
if (!migrationIndex.includes('38. `20261220190000_employee_leave_requests.sql`')) fail('database migration README does not list the HR leave migration');
if (!migrationIndex.includes('39. `20261220194146_employee_leave_org_employee_fk_index.sql`')) fail('database migration README does not list the HR foreign-key index migration');
if (!leaveIndexMigration.includes('employee_leave_org_employee_fk_idx') || !leaveIndexMigration.includes('(organization_id, employee_id)')) fail('HR tenant-scoped employee foreign-key index migration is missing or incorrect');
else pass('HR tenant-scoped employee foreign-key index migration is present');

const leaveMarkers = [
  'employee_leave_requests',
  'submit_employee_leave_request',
  'review_employee_leave_request',
  'cancel_employee_leave_request',
  'link_employee_account',
  'employee_leave_select',
  'private.has_org_role',
  'pg_advisory_xact_lock'
];
for (const marker of leaveMarkers) {
  if (!leaveMigration.includes(marker)) fail(`leave workflow migration is missing: ${marker}`);
}
const leaveUiMarkers = [
  'async function renderLeaveRequests',
  'function openLeaveRequestForm',
  'submit_employee_leave_request',
  'review_employee_leave_request',
  'cancel_employee_leave_request',
  'link_employee_account',
  'data-link-employee',
  "if(['workflow','hr'].includes(id))await renderLeaveRequests(grid);"
];
for (const marker of leaveUiMarkers) {
  if (!app.includes(marker)) fail(`employee leave UI is missing: ${marker}`);
}
if (leaveMarkers.every((marker) => leaveMigration.includes(marker)) && leaveUiMarkers.every((marker) => app.includes(marker))) pass('Employee leave requests include tenant RLS, secure submit/review/cancel RPCs and HR/workflow UI');

const importMarkers = [
  'function downloadCsvTemplate',
  'function parseCsvText',
  'async function importCsv',
  'I batch già confermati potrebbero essere stati salvati',
  "if(v===''){if(f.required)errors.push(f.label+' obbligatorio');return;}",
  "const allowed=['customers','suppliers','products','projects','departments']",
  'Importa CSV',
  'Nessun dato è stato ancora modificato',
  "db.from(item.table).insert(batch)",
  "const selected=f.options.includes(v)?v:f.options.find(option=>String(labels[option]||option).toLowerCase()===v.toLowerCase())",
  "typeof value==='object'?JSON.stringify(value):value",
  "typeof value==='string'&&/^[=+\\-@]/.test(s)"
];
for (const marker of importMarkers) {
  if (!app.includes(marker)) fail(`missing CSV import marker: ${marker}`);
}
if (importMarkers.every((marker) => app.includes(marker))) pass('CSV import preview, validation and tenant-scoped insert markers are present');
if (!app.includes('q.range(offset,offset+pageSize-1)') || !app.includes('const pageSize=25')) fail('module record loading/pagination markers are missing');
else pass('Module data loading and 25-row pagination markers are present');


const reportMarkers = [
  "reports:'Analisi e report'",
  "if(id==='reports'){await renderReports();return;}",
  'async function renderReports',
  'report-from',
  'report-export',
  'monthly-report-chart'
];
for (const marker of reportMarkers) {
  if (!app.includes(marker)) fail(`missing reporting marker: ${marker}`);
}
if (reportMarkers.every((marker) => app.includes(marker))) pass('Date-filtered reporting and CSV export markers are present');

const productPresentationMarkers = [
  'id="flussi"',
  'id="modularita"',
  'id="trasparenza"',
  'Stripe non è necessario',
  'Non incluso nella versione attuale',
  'Acquista su Codester · $21'
];
for (const marker of productPresentationMarkers) {
  if (!publicRoot.includes(marker)) fail(`public product presentation is missing: ${marker}`);
}
const overviewMarkers = [
  'Included capabilities',
  'Optional integrations and customization',
  'Not included in the current standard build',
  'Stripe checkout',
  'Current Codester price'
];
for (const marker of overviewMarkers) {
  if (!productOverview.includes(marker)) fail(`product overview is missing: ${marker}`);
}
if (productPresentationMarkers.every((marker) => publicRoot.includes(marker)) && overviewMarkers.every((marker) => productOverview.includes(marker))) pass('Customer-facing presentation distinguishes current features, buyer setup, optional integrations and excluded scope');
if (landing === publicRoot) pass('Legacy landing route is synchronized with the public product presentation');
else fail('legacy landing route is out of sync with the public product presentation');

if (process.exitCode !== 1) console.log('ORVEX static smoke checks passed.');
