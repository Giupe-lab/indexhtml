import { cpSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
const src='erp', out='dist/orvex-erp';
rmSync('dist',{recursive:true,force:true}); mkdirSync(out,{recursive:true});
const copy=(a,b)=>cpSync(a,join(out,b),{recursive:true});
copy(join(src,'app.html'),'index.html'); copy(join(src,'demo.html'),'demo.html');
copy(join(src,'USER_GUIDE.md'),'USER_GUIDE.md'); copy(join(src,'BUYER_INSTALLATION_GUIDE.md'),'INSTALLATION_GUIDE.md'); copy(join(src,'QA_CHECKLIST.md'),'QA_CHECKLIST.md');
let qa=readFileSync(join(out,'QA_CHECKLIST.md'),'utf8').replace(/Nexora|NEXORA|nexora/g,'ORVEX');
qa=qa.replace('designated ORVEX owner account','designated buyer owner account');
writeFileSync(join(out,'QA_CHECKLIST.md'),qa);
copy(join(src,'database/migrations'),'database/migrations');
let app=readFileSync(join(src,'app.js'),'utf8');
const config=/createClient\('https:\/\/[^']+','sb_publishable_[^']+'\)/;
if(!config.test(app)) throw Error('Seller Supabase config not found; refusing package');
app=app.replace(config,"createClient('YOUR_SUPABASE_PROJECT_URL','YOUR_SUPABASE_PUBLISHABLE_KEY')");
if(/gumdmiqarhbcsjqhimei|sb_publishable_[A-Za-z0-9_-]+/.test(app)) throw Error('Seller Supabase config remains');
writeFileSync(join(out,'app.js'),app);
const ownerPath=join(out,'database/migrations/20261129113620_platform_owner_identity.sql');
let owner=readFileSync(ownerPath,'utf8');
const seed=/insert into private\.platform_owners \(user_id\)[\s\S]*?on conflict \(user_id\) do nothing;\s*/;
if(!seed.test(owner)) throw Error('Seller owner seed not found; refusing package');
writeFileSync(ownerPath,owner.replace(seed,'-- Buyer assigns their own Platform Owner after creating the first Auth account.\n'));
const migrations=readdirSync(join(out,'database/migrations')).filter(x=>x.endsWith('.sql')).sort((a,b)=>{if(a==='20261128_tenant_hardening.sql')return 1;if(b==='20261128_tenant_hardening.sql')return -1;return a.localeCompare(b);});
writeFileSync(join(out,'database/migrations/README.md'),'# ORVEX ERP — Database setup\n\nApply every SQL migration below to a new, empty Supabase project, in this exact order. Run one file at a time; stop if any fails.\n\n'+migrations.map((x,i)=>(i+1)+'. `'+x+'`').join('\n')+'\n\nThe first registered user becomes workspace owner when creating the first workspace. Platform Owner is a separate optional global role and is not required for normal company use. Never put a secret/service-role key in browser code.\n');
let guide=readFileSync(join(out,'INSTALLATION_GUIDE.md'),'utf8');
guide=guide.replace('The current database is built from the 35 timestamped files in `database/migrations/`.','The current database is built from the ordered SQL files in `database/migrations/`, including the tenant-hardening migration. Apply every listed file in order.');
guide=guide.replace('4. Check the company profile and default warehouse.','5. Check the company profile and default warehouse.').replace('5. Add a second test user and invite them with a restricted role.','6. Add a second test user and invite them with a restricted role.').replace('6. Confirm that each user sees only the workspace and functions allowed by their role.','7. Confirm that each user sees only the workspace and functions allowed by their role.');
writeFileSync(join(out,'INSTALLATION_GUIDE.md'),guide);
writeFileSync(join(out,'README.md'), [
  '# ORVEX ERP — Buyer Package',
  '',
  'Self-hosted source package. Configure your own Supabase project before launch.',
  '',
  '- index.html: authenticated app entry point.',
  '- app.js: frontend logic; replace the two Supabase placeholders.',
  '- demo.html: standalone fictional-data demo.',
  '- database/migrations/: ordered database setup.',
  '- INSTALLATION_GUIDE.md and USER_GUIDE.md: deployment and usage.',
  '',
  'Create a dedicated Supabase project, apply all migrations, configure the Project URL and publishable key in app.js, configure Auth/SMTP/HTTPS, register and confirm the first user, create the first workspace (the user automatically becomes its owner), then complete manual acceptance tests. This is not certified accounting or Italian SDI e-invoicing software. Never expose a secret/service-role key in browser files.',
  ''
].join('\n'));

const files=[]; const walk=d=>{for(const x of readdirSync(d,{withFileTypes:true})){const p=join(d,x.name); if(x.isDirectory())walk(p);else files.push(p)}}; walk(out);
for(const f of files){const s=readFileSync(f,'utf8'); for(const token of ['gumdmiqarhbcsjqhimei','f2525d39-e7c8-43af-8e8e-1c9fc7d5e002','sb_publishable_','Nexora','NEXORA','nexora']) if(s.includes(token)) throw Error('Seller-specific value remains in '+f);}
console.log('Prepared sanitized buyer package with '+migrations.length+' migrations and '+files.length+' files.');
