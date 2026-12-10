import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve('crm');
const read = file => fs.readFileSync(path.join(root, file), 'utf8');
const app = read('index.html');
const js = read('app.js');
const demo = read('demo.html');
const sql = read('supabase/migrations/20261210131803_klyro_cloud_setup.sql');
const listing = read('MARKETPLACE-LISTING.md');
const guide = read('INSTALLATION_GUIDE.md');
let failures = 0;
function check(condition, message) {
  if (condition) console.log('✓ ' + message);
  else { console.error('✗ ' + message); failures++; }
}

check(app.includes('id="authScreen"') && app.includes('id="workspaceScreen"'), 'Cloud authentication and workspace screens exist');
check(app.includes('type="module" src="app.js"'), 'Cloud application loads the separate app.js module');
check(js.includes("createClient") && js.includes("YOUR_SUPABASE_PROJECT_URL") && js.includes("YOUR_SUPABASE_PUBLISHABLE_KEY"), 'Buyer Supabase configuration placeholders are present');
check(js.includes("signUp") && js.includes("signInWithPassword") && js.includes("resetPasswordForEmail"), 'Email sign-up, sign-in and password reset are implemented');
check(js.includes("klyro_create_workspace") && js.includes("klyro_contacts") && js.includes("klyro_tasks") && js.includes("klyro_activities"), 'Cloud workspace and CRM data workflows are wired');
check(!/localStorage\.(getItem|setItem|removeItem)/.test(js), 'Cloud CRM records are not stored directly in browser localStorage');
check(!/service_role|sb_secret_|SUPABASE_SERVICE_ROLE/i.test(js), 'No service-role or secret key is used in the browser');
check(demo.includes('localStorage') && demo.includes('Restore sample data'), 'Separate public demo keeps fictional sample data locally');
check((sql.match(/enable row level security/gi) || []).length === 4, 'RLS is enabled on all four KLYRO tables');
check((sql.match(/create policy/gi) || []).length >= 10, 'Tenant-scoped RLS policies are defined');
check(sql.includes('security invoker') && !/security definer/i.test(sql), 'Workspace bootstrap function uses invoker privileges');
check(sql.includes('on delete set null (contact_id)'), 'Task and activity links are constrained to the same workspace');
check(guide.includes('20261210131803_klyro_cloud_setup.sql') && guide.includes('Publishable key'), 'Buyer installation guide names the migration and safe client key');
check(listing.includes('/crm/demo.html') && listing.includes('buyer') && listing.includes('Supabase'), 'Marketplace copy accurately describes buyer-owned cloud hosting');

if (failures) process.exit(1);
console.log('KLYRO static smoke checks passed.');
