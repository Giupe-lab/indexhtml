import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

const db = createClient('https://gumdmiqarhbcsjqhimei.supabase.co','sb_publishable_wQuEEHXZFkqf6U9rXGDvEw_QyV9MhvV');
let user=null, org=null, role=null, memberships=[], page='overview', filter='', toastTimer=null, platformOwner=false;
const $ = (s,root=document) => root.querySelector(s);
const esc = v => String(v ?? '').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const money = v => new Intl.NumberFormat('it-IT',{style:'currency',currency:'EUR'}).format(Number(v||0));
const dateFmt = v => v ? new Date(String(v).slice(0,10)+'T12:00:00').toLocaleDateString('it-IT') : '—';
const labels = {
 active:'Attivo',inactive:'Inattivo',prospect:'Prospect',income:'Entrata',expense:'Uscita',draft:'Bozza',posted:'Registrato',void:'Annullato',
 lead:'Lead',contacted:'Contattato',qualified:'Qualificato',proposal:'Proposta',negotiation:'Negoziazione',won:'Vinto',lost:'Perso',
 planned:'Pianificato',on_hold:'In pausa',completed:'Completato',cancelled:'Annullato',todo:'Da fare',in_progress:'In corso',blocked:'Bloccato',done:'Completato',
 low:'Bassa',medium:'Media',high:'Alta',urgent:'Urgente',sent:'Inviato',accepted:'Accettato',rejected:'Rifiutato',expired:'Scaduto',converted:'Convertito',
 issued:'Emessa',partially_paid:'Parzialmente incassata',paid:'Pagata',overdue:'Scaduta',confirmed:'Confermato',processing:'In lavorazione',fulfilled:'Evaso',ordered:'Ordinato',partially_received:'Parzialmente ricevuto',received:'Ricevuto',
 pending:'In attesa',approved:'Approvato',rejected:'Rifiutato',skipped:'Saltato',receipt:'Carico',issue:'Scarico',adjustment:'Rettifica',
 full_time:'Tempo pieno',part_time:'Part-time',contractor:'Collaboratore',temporary:'Temporaneo',intern:'Tirocinio',on_leave:'In congedo',
 bank_transfer:'Bonifico',cash:'Contanti',card:'Carta',direct_debit:'Addebito diretto',contract:'Contratto',quote:'Preventivo',order:'Ordine',invoice:'Fattura',receipt:'Ricevuta',policy:'Policy',other:'Altro',
 owner:'Proprietario',admin:'Amministratore',manager:'Responsabile',finance:'Finanza',sales:'Commerciale',hr:'Risorse umane',employee:'Dipendente',
 expense:'Spesa',purchase:'Acquisto',leave:'Permesso',document:'Documento',system:'Sistema'
};
const F=(name,label,type='text',required=false,extra={})=>({name,label,type,required,...extra});
const rel=(table,label)=>({table,label});
const modules = {
 sales:{title:'CRM e vendite',desc:'Clienti, opportunità commerciali, preventivi e ordini di vendita.',items:[
  {table:'customers',title:'Clienti e contatti',key:'id',fields:[F('name','Nome / referente','text',true),F('company_name','Azienda','text'),F('email','Email','email'),F('phone','Telefono','tel'),F('status','Stato','select',false,{options:['active','inactive','prospect']}),F('notes','Note','textarea')],cols:[['name','Nome'],['company_name','Azienda'],['email','Email'],['phone','Telefono'],['status','Stato']]},
  {table:'deals',title:'Opportunità',key:'id',fields:[F('title','Opportunità','text',true),F('customer_id','Cliente','relation',false,{relation:rel('customers','name')}),F('stage','Fase','select',false,{options:['lead','contacted','qualified','proposal','negotiation','won','lost']}),F('amount','Valore (€)','number'),F('expected_close','Chiusura prevista','date')],cols:[['title','Opportunità'],{key:'customer_id',label:'Cliente',relation:rel('customers','name')},['stage','Fase'],['amount','Valore'],['expected_close','Chiusura']]},
  {table:'sales_quotes',title:'Preventivi',key:'id',convert:true,fields:[F('quote_number','Numero preventivo','text',true),F('customer_id','Cliente','relation',true,{relation:rel('customers','name')}),F('deal_id','Opportunità','relation',false,{relation:rel('deals','title')}),F('status','Stato','select',false,{options:['draft','sent','accepted','rejected','expired']}),F('issue_date','Data emissione','date',true),F('valid_until','Valido fino al','date'),F('subtotal','Imponibile (€)','number'),F('tax_total','Imposte (€)','number'),F('total','Totale (€)','number'),F('notes','Note','textarea')],cols:[['quote_number','Numero'],{key:'customer_id',label:'Cliente',relation:rel('customers','name')},['status','Stato'],['issue_date','Data'],['total','Totale']]},
  {table:'sales_quote_items',title:'Righe preventivo',key:'id',order:null,fields:[F('quote_id','Preventivo','relation',true,{relation:rel('sales_quotes','quote_number')}),F('product_id','Prodotto','relation',false,{relation:rel('products','name')}),F('description','Descrizione','text',true),F('quantity','Quantità','number',true),F('unit_price','Prezzo unitario (€)','number',true),F('tax_rate','Aliquota IVA (%)','number')],cols:[{key:'quote_id',label:'Preventivo',relation:rel('sales_quotes','quote_number')},{key:'product_id',label:'Prodotto',relation:rel('products','name')},['description','Descrizione'],['quantity','Quantità'],['unit_price','Prezzo'],['line_total','Totale riga']],readonlyGenerated:['line_total']},
  {table:'sales_orders',title:'Ordini di vendita',key:'id',confirm:true,cancel:true,fulfill:true,invoice:true,fields:[F('order_number','Numero ordine','text',true),F('customer_id','Cliente','relation',true,{relation:rel('customers','name')}),F('quote_id','Preventivo origine','relation',false,{relation:rel('sales_quotes','quote_number')}),F('order_date','Data ordine','date',true),F('delivery_date','Consegna prevista','date'),F('subtotal','Imponibile (€)','number'),F('tax_total','Imposte (€)','number'),F('total','Totale (€)','number'),F('notes','Note','textarea')],cols:[['order_number','Numero'],{key:'customer_id',label:'Cliente',relation:rel('customers','name')},['status','Stato'],['order_date','Data'],['total','Totale']]},
  {table:'sales_order_items',title:'Righe ordini vendita',key:'id',order:null,fields:[F('order_id','Ordine','relation',true,{relation:rel('sales_orders','order_number')}),F('product_id','Prodotto','relation',false,{relation:rel('products','name')}),F('description','Descrizione','text',true),F('quantity','Quantità','number',true),F('unit_price','Prezzo unitario (€)','number',true),F('tax_rate','Aliquota IVA (%)','number')],cols:[{key:'order_id',label:'Ordine',relation:rel('sales_orders','order_number')},{key:'product_id',label:'Prodotto',relation:rel('products','name')},['description','Descrizione'],['quantity','Quantità'],['unit_price','Prezzo'],['line_total','Totale riga']]}
 ]},
 procurement:{title:'Acquisti e fornitori',desc:'Anagrafica fornitori, ordini di acquisto e controllo delle forniture.',items:[
  {table:'suppliers',title:'Fornitori',key:'id',fields:[F('name','Ragione sociale','text',true),F('tax_id','Codice fiscale','text'),F('email','Email','email'),F('phone','Telefono','tel'),F('address','Indirizzo','text'),F('city','Città','text'),F('country','Paese','text'),F('payment_terms','Termini di pagamento','text'),F('status','Stato','select',false,{options:['active','inactive']}),F('notes','Note','textarea')],cols:[['name','Fornitore'],['tax_id','ID fiscale'],['email','Email'],['phone','Telefono'],['status','Stato']]},
  {table:'purchase_orders',title:'Ordini di acquisto',key:'id',submit:true,cancelPurchase:true,receive:true,fields:[F('purchase_number','Numero ordine','text',true),F('supplier_id','Fornitore','relation',true,{relation:rel('suppliers','name')}),F('order_date','Data ordine','date',true),F('expected_date','Consegna prevista','date'),F('subtotal','Imponibile (€)','number'),F('tax_total','Imposte (€)','number'),F('total','Totale (€)','number'),F('notes','Note','textarea')],cols:[['purchase_number','Numero'],{key:'supplier_id',label:'Fornitore',relation:rel('suppliers','name')},['status','Stato'],['order_date','Data'],['total','Totale']]},
  {table:'purchase_order_items',title:'Righe ordini acquisto',key:'id',order:null,fields:[F('purchase_order_id','Ordine acquisto','relation',true,{relation:rel('purchase_orders','purchase_number')}),F('product_id','Prodotto','relation',false,{relation:rel('products','name')}),F('description','Descrizione','text',true),F('quantity','Quantità ordinata','number',true),F('unit_cost','Costo unitario (€)','number',true),F('tax_rate','Aliquota IVA (%)','number')],cols:[{key:'purchase_order_id',label:'Ordine',relation:rel('purchase_orders','purchase_number')},{key:'product_id',label:'Prodotto',relation:rel('products','name')},['description','Descrizione'],['quantity','Ordinata'],['received_quantity','Ricevuta'],['unit_cost','Costo']]}
 ]},
 inventory:{title:'Magazzino',desc:'Catalogo prodotti, sedi, giacenze e movimenti tracciati.',items:[
  {table:'products',title:'Catalogo prodotti',key:'id',fields:[F('sku','SKU','text'),F('name','Nome prodotto','text',true),F('category','Categoria','text'),F('unit_price','Prezzo vendita (€)','number'),F('cost_price','Costo unitario (€)','number'),F('stock_min','Scorta minima','number')],cols:[['sku','SKU'],['name','Prodotto'],['category','Categoria'],['unit_price','Prezzo'],['stock_qty','Giacenza'],['stock_min','Scorta minima']]},
  {table:'warehouses',title:'Magazzini',key:'id',fields:[F('code','Codice','text',true),F('name','Nome magazzino','text',true),F('address','Indirizzo','text'),F('is_default','Magazzino predefinito','boolean'),F('active','Attivo','boolean')],cols:[['code','Codice'],['name','Magazzino'],['address','Indirizzo'],['is_default','Predefinito'],['active','Attivo']]},
  {table:'stock_movements',title:'Movimenti di magazzino',key:'id',rpc:'post_stock_movement',noEdit:true,noDelete:true,fields:[F('product_id','Prodotto','relation',true,{relation:rel('products','name')}),F('warehouse_id','Magazzino','relation',true,{relation:rel('warehouses','name')}),F('movement_type','Tipo movimento','select',true,{options:['receipt','issue','adjustment']}),F('quantity','Quantità','number',true),F('unit_cost','Costo unitario (€)','number'),F('reason','Causale','text')],cols:[{key:'product_id',label:'Prodotto',relation:rel('products','name')},{key:'warehouse_id',label:'Magazzino',relation:rel('warehouses','name')},['movement_type','Tipo'],['quantity','Quantità'],['unit_cost','Costo'],['movement_date','Data']]},
  {table:'warehouse_stock',title:'Giacenze per magazzino',key:'id',readOnly:true,order:'updated_at',fields:[],cols:[{key:'product_id',label:'Prodotto',relation:rel('products','name')},{key:'warehouse_id',label:'Magazzino',relation:rel('warehouses','name')},['quantity','Giacenza'],['updated_at','Aggiornamento']]}
 ]},
 projects:{title:'Progetti e attività',desc:'Pianificazione, budget, responsabilità e avanzamento del lavoro.',items:[
  {table:'projects',title:'Progetti',key:'id',fields:[F('name','Nome progetto','text',true),F('description','Descrizione','textarea'),F('status','Stato','select',false,{options:['planned','active','on_hold','completed','cancelled']}),F('start_date','Data inizio','date'),F('due_date','Scadenza','date'),F('budget','Budget (€)','number')],cols:[['name','Progetto'],['status','Stato'],['start_date','Inizio'],['due_date','Scadenza'],['budget','Budget']]},
  {table:'project_tasks',title:'Attività e task',key:'id',fields:[F('project_id','Progetto','relation',true,{relation:rel('projects','name')}),F('title','Attività','text',true),F('description','Descrizione','textarea'),F('status','Stato','select',false,{options:['todo','in_progress','blocked','done']}),F('priority','Priorità','select',false,{options:['low','medium','high','urgent']}),F('assigned_user_id','ID utente assegnato','text'),F('due_date','Scadenza','date')],cols:[{key:'project_id',label:'Progetto',relation:rel('projects','name')},['title','Attività'],['status','Stato'],['priority','Priorità'],['due_date','Scadenza']]}
 ]},
 finance:{title:'Finanza',desc:'Registro operativo di entrate e uscite, con riferimenti a clienti e fornitori.',items:[
  {table:'finance_transactions',title:'Movimenti finanziari',key:'id',fields:[F('kind','Tipo','select',true,{options:['income','expense']}),F('category','Categoria','text',true),F('description','Descrizione','text',true),F('amount','Importo (€)','number',true),F('transaction_date','Data movimento','date',true),F('status','Stato','select',false,{options:['draft','posted','void']}),F('customer_id','Cliente','relation',false,{relation:rel('customers','name')}),F('supplier_id','Fornitore','relation',false,{relation:rel('suppliers','name')}),F('reference_code','Riferimento','text')],cols:[['kind','Tipo'],['category','Categoria'],['description','Descrizione'],['amount','Importo'],['transaction_date','Data'],['status','Stato']]},
  {table:'sales_invoices',title:'Fatture gestionali',key:'id',readOnly:true,issue:true,pay:true,fields:[],cols:[['invoice_number','Numero'],{key:'customer_id',label:'Cliente',relation:rel('customers','name')},['status','Stato'],['issue_date','Emissione'],['due_date','Scadenza'],['total','Totale'],['amount_paid','Incassato']]},
  {table:'sales_invoice_items',title:'Righe fattura',key:'id',readOnly:true,order:null,fields:[],cols:[{key:'invoice_id',label:'Fattura',relation:rel('sales_invoices','invoice_number')},{key:'product_id',label:'Prodotto',relation:rel('products','name')},['description','Descrizione'],['quantity','Quantità'],['unit_price','Prezzo'],['line_total','Totale riga']]},
  {table:'invoice_payments',title:'Incassi fatture',key:'id',readOnly:true,fields:[],cols:[{key:'invoice_id',label:'Fattura',relation:rel('sales_invoices','invoice_number')},['payment_date','Data'],['amount','Importo'],['payment_method','Metodo'],['reference','Riferimento']]}
 ]},
 hr:{title:'Risorse umane',desc:'Organigramma, reparti e anagrafica del personale. I dati HR sono riservati ai ruoli autorizzati.',items:[
  {table:'departments',title:'Reparti',key:'id',fields:[F('name','Nome reparto','text',true),F('description','Descrizione','textarea'),F('manager_employee_id','Responsabile','relation',false,{relation:rel('employees','first_name')})],cols:[['name','Reparto'],['description','Descrizione'],{key:'manager_employee_id',label:'Responsabile',relation:rel('employees','first_name')}]},
  {table:'employees',title:'Dipendenti',key:'id',fields:[F('employee_code','Matricola','text'),F('first_name','Nome','text',true),F('last_name','Cognome','text',true),F('department_id','Reparto','relation',false,{relation:rel('departments','name')}),F('work_email','Email aziendale','email'),F('phone','Telefono','tel'),F('job_title','Ruolo professionale','text'),F('employment_type','Contratto','select',false,{options:['full_time','part_time','contractor','temporary','intern']}),F('status','Stato','select',false,{options:['active','on_leave','inactive']}),F('hire_date','Data assunzione','date'),F('termination_date','Data cessazione','date'),F('notes','Note','textarea')],cols:[['employee_code','Matricola'],['first_name','Nome'],['last_name','Cognome'],{key:'department_id',label:'Reparto',relation:rel('departments','name')},['job_title','Ruolo'],['status','Stato']]}
 ]},
 documents:{title:'Documenti',desc:'Archivio documentale privato con accesso per organizzazione e permessi di ruolo.',items:[
  {table:'documents',title:'Archivio documenti',key:'id',readOnly:true,download:true,fields:[],cols:[['title','Titolo'],['document_type','Tipo'],['mime_type','Formato'],['file_size','Dimensione'],['created_at','Caricato il'],['storage_path','Percorso']]}
 ]},
 workflow:{title:'Approvazioni e workflow',desc:'Richieste aziendali, tracciamento delle decisioni e storico approvativo.',items:[
  {table:'approval_requests',title:'Richieste di approvazione',key:'id',approval:true,fields:[F('title','Titolo richiesta','text',true),F('description','Descrizione','textarea'),F('request_type','Tipo richiesta','select',true,{options:['expense','purchase','leave','document','other']}),F('amount','Importo (€)','number')],cols:[['title','Richiesta'],['request_type','Tipo'],['amount','Importo'],['status','Stato'],['created_at','Creata']]},
  {table:'approval_steps',title:'Passaggi approvativi',key:'id',order:null,fields:[F('request_id','Richiesta','relation',true,{relation:rel('approval_requests','title')}),F('step_order','Ordine passaggio','number',true),F('approver_user_id','ID approvatore','text'),F('status','Stato','select',false,{options:['pending','approved','rejected','skipped']}),F('note','Nota','textarea')],cols:[{key:'request_id',label:'Richiesta',relation:rel('approval_requests','title')},['step_order','Passaggio'],['status','Stato'],['note','Nota']]}
 ]},
 admin:{title:'Utenti e impostazioni',desc:'Configurazione aziendale, accessi, inviti, notifiche e registro delle attività.',items:[
  {table:'company_settings',title:'Dati aziendali',key:'organization_id',singleton:true,order:null,fields:[F('legal_name','Ragione sociale','text'),F('tax_id','Codice fiscale','text'),F('vat_number','Partita IVA','text'),F('pec_email','PEC','email'),F('phone','Telefono','tel'),F('email','Email','email'),F('website','Sito web','url'),F('address','Indirizzo','text'),F('city','Città','text'),F('postal_code','CAP','text'),F('country','Paese','text'),F('currency','Valuta ISO','text'),F('timezone','Fuso orario','text')],cols:[['legal_name','Ragione sociale'],['vat_number','Partita IVA'],['email','Email'],['city','Città'],['country','Paese']]},
  {table:'organization_members',title:'Membri del workspace',key:'id',readOnly:true,members:true,fields:[],cols:[['display_name','Nome'],['email','Email'],['role','Ruolo'],['created_at','Dal']] },
  {table:'organization_invitations',title:'Inviti',key:'id',readOnly:true,fields:[],cols:[['email','Email'],['role','Ruolo'],['expires_at','Scadenza'],['accepted_at','Accettato il']]},
  {table:'notifications',title:'Notifiche',key:'id',readOnly:true,fields:[],cols:[['title','Notifica'],['body','Dettaglio'],['category','Categoria'],['created_at','Data'],['read_at','Letta il']]},
  {table:'audit_logs',title:'Registro attività',key:'id',readOnly:true,fields:[],cols:[['action','Azione'],['entity_type','Modulo'],['entity_id','Record'],['actor_user_id','Utente'],['created_at','Data']]}
 ]}
};
const pageTitles={overview:'Dashboard',reports:'Analisi e report',sales:'CRM e vendite',procurement:'Acquisti e fornitori',inventory:'Magazzino',projects:'Progetti e attività',finance:'Finanza',hr:'Risorse umane',documents:'Documenti',workflow:'Approvazioni',admin:'Utenti e impostazioni',platform:'Console piattaforma'};
function toast(message){const el=$('#toast');el.textContent=message;el.style.display='block';clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.style.display='none',4300);}
function authGate(){
 document.body.classList.add('orvex-lock');
 if($('#auth-overlay'))return;
 let overlay=document.createElement('div');overlay.className='auth-overlay';overlay.id='auth-overlay';
 overlay.innerHTML='<div class="auth-card"><h1>ORVEX<span style="color:#8198ff">.</span></h1><p>Enterprise workspace · Accesso sicuro</p><form id="auth-form"><label>Email aziendale</label><input id="auth-email" type="email" autocomplete="email" required><label>Password</label><input id="auth-password" type="password" minlength="8" autocomplete="current-password" required><button class="btn primary" id="auth-submit" type="submit">Accedi</button></form><button class="auth-link" id="auth-mode" type="button">Crea un account</button><button class="auth-link" id="auth-reset" type="button">Hai dimenticato la password?</button><a class="auth-link" href="./demo.html" target="_blank" rel="noopener" style="display:block;text-align:center;text-decoration:none">Esplora la demo interattiva ↗</a><div class="error" id="auth-error"></div></div>';
 document.body.appendChild(overlay);
 let mode='login';
 $('#auth-mode').onclick=()=>{mode=mode==='login'?'signup':'login';$('#auth-submit').textContent=mode==='signup'?'Crea account':'Accedi';$('#auth-mode').textContent=mode==='signup'?'Hai già un account? Accedi':'Crea un account';$('#auth-reset').style.display=mode==='login'?'block':'none';};
 $('#auth-reset').onclick=async()=>{const email=$('#auth-email').value.trim();if(!email){$('#auth-error').textContent='Inserisci prima la tua email.';return;}const {error}=await db.auth.resetPasswordForEmail(email,{redirectTo:location.href.split('?')[0]});$('#auth-error').textContent=error?error.message:'Se l’account esiste, riceverai un link per reimpostare la password.';};
 $('#auth-form').onsubmit=async e=>{e.preventDefault();const button=$('#auth-submit');button.disabled=true;button.textContent='Attendere…';$('#auth-error').textContent='';try{const email=$('#auth-email').value.trim(),password=$('#auth-password').value;if(mode==='signup'){const {data,error}=await db.auth.signUp({email,password,options:{emailRedirectTo:location.href}});if(error)throw error;if(!data.session){$('#auth-error').textContent='Account creato. Controlla la casella email, conferma l’indirizzo e poi accedi.';button.disabled=false;button.textContent='Crea account';return;}}else{const {error}=await db.auth.signInWithPassword({email,password});if(error)throw error;}await boot();}catch(err){$('#auth-error').textContent=err.message||'Accesso non riuscito.';}finally{button.disabled=false;button.textContent=mode==='signup'?'Crea account':'Accedi';}};
}
function showPasswordRecovery(){
 if(!$('#auth-overlay'))authGate();
 const overlay=$('#auth-overlay');
 overlay.innerHTML='<div class="auth-card"><h1>ORVEX<span style="color:#8198ff">.</span></h1><p>Imposta una nuova password per il tuo account.</p><form id="recovery-form"><label>Nuova password</label><input id="new-password" type="password" minlength="10" autocomplete="new-password" required><label>Conferma password</label><input id="confirm-password" type="password" minlength="10" autocomplete="new-password" required><button class="btn primary" type="submit">Aggiorna password</button></form><div class="error" id="recovery-error"></div></div>';
 $('#recovery-form').onsubmit=async e=>{e.preventDefault();const password=$('#new-password').value;if(password!==$('#confirm-password').value){$('#recovery-error').textContent='Le password non coincidono.';return;}const button=e.currentTarget.querySelector('button');button.disabled=true;try{const {error}=await db.auth.updateUser({password});if(error)throw error;history.replaceState({},'',location.pathname);toast('Password aggiornata.');await boot();}catch(err){$('#recovery-error').textContent=err.message;button.disabled=false;}};
}
async function boot(){
 const {data:{session},error:sessionError}=await db.auth.getSession();if(sessionError)throw sessionError;user=session?.user||null;
 if(!user){if(!$('#auth-overlay'))authGate();return;}
 const inviteToken=new URLSearchParams(location.search).get('invite');
 if(inviteToken){const {error}=await db.rpc('accept_org_invitation',{p_token:inviteToken});if(error)toast('Invito: '+error.message);else toast('Invito accettato. Benvenuto nel workspace.');history.replaceState({},'',location.pathname);}
 const {data:members,error}=await db.from('organization_members').select('organization_id,role').eq('user_id',user.id).order('created_at',{ascending:true});
 if(error)throw error;
 if(!members?.length){showWorkspaceCreate();return;}
 memberships=members;
 const {data:orgs,error:orgError}=await db.from('organizations').select('id,name').in('id',members.map(m=>m.organization_id));if(orgError)throw orgError;
 const chosen=members[0];role=chosen.role;org=orgs.find(o=>o.id===chosen.organization_id);
 if(!org)throw new Error('Workspace non disponibile per questo account.');
 launch(orgs);
}
function showWorkspaceCreate(){
 const gate=$('#auth-overlay');if(!gate)authGate();
 const overlay=$('#auth-overlay');overlay.innerHTML='<div class="auth-card"><h1>ORVEX<span style="color:#8198ff">.</span></h1><p>Configura il tuo primo workspace aziendale. Sarai il proprietario e potrai invitare il tuo team.</p><form id="workspace-form"><label>Nome azienda</label><input id="workspace-name" minlength="2" maxlength="120" required placeholder="Es. Azienda S.r.l."><button class="btn primary" type="submit">Crea workspace</button></form><div class="error" id="workspace-error"></div><button class="auth-link" id="workspace-logout" type="button">Esci</button></div>';
 $('#workspace-logout').onclick=async()=>{const button=$('#workspace-logout');button.disabled=true;try{const {error}=await db.auth.signOut();if(error)throw error;user=null;org=null;memberships=[];role='employee';platformOwner=false;$('#auth-overlay')?.remove();authGate();}catch(err){button.disabled=false;$('#workspace-error').textContent=err.message||'Impossibile completare la disconnessione.';}};
 $('#workspace-form').onsubmit=async e=>{e.preventDefault();const button=e.currentTarget.querySelector('button');button.disabled=true;try{const {data,error}=await db.rpc('create_organization',{p_name:$('#workspace-name').value.trim()});if(error)throw error;const {data:o,error:oe}=await db.from('organizations').select('id,name').eq('id',data).single();if(oe)throw oe;org=o;role='owner';memberships=[{organization_id:o.id,role:'owner'}];launch([o]);}catch(err){$('#workspace-error').textContent=err.message;}finally{button.disabled=false;}};
}
function launch(orgs=[]){
 document.body.classList.remove('orvex-lock');$('#auth-overlay')?.remove();
 $('#avatar').textContent=(user.email||'OR').slice(0,2).toUpperCase();
 const top=$('.topright');
 if(orgs.length>1&&!$('#org-switch')){const sw=document.createElement('select');sw.id='org-switch';sw.className='org-switch';sw.innerHTML=orgs.map(o=>'<option value="'+esc(o.id)+'" '+(o.id===org.id?'selected':'')+'>'+esc(o.name)+'</option>').join('');top.insertBefore(sw,$('#avatar'));sw.onchange=()=>{org=orgs.find(o=>o.id===sw.value);role=memberships.find(m=>m.organization_id===org.id)?.role||'employee';$('#org-label').textContent=org.name;$('#role-label').textContent=labels[role]||role;applyNavigationAccess();navigate('overview');};}
 if(!$('#org-label')){const tag=document.createElement('span');tag.id='org-label';tag.className='status';tag.textContent=org.name;top.insertBefore(tag,$('#avatar'));}
 const roleTag=document.createElement('span');roleTag.className='toolbar-note';roleTag.textContent=labels[role]||role;roleTag.id='role-label';top.insertBefore(roleTag,$('#avatar'));
 if(!$('#logoutBtn')){const logout=document.createElement('button');logout.id='logoutBtn';logout.className='btn logout-btn';logout.textContent='Esci';top.insertBefore(logout,$('#avatar'));logout.onclick=async()=>{logout.disabled=true;logout.textContent='Uscita…';try{const {error}=await db.auth.signOut();if(error)throw error;user=null;org=null;memberships=[];role='employee';platformOwner=false;$('#logoutBtn')?.remove();$('#org-switch')?.remove();$('#org-label')?.remove();$('#role-label')?.remove();$('#auth-overlay')?.remove();authGate();}catch(err){logout.disabled=false;logout.textContent='Esci';toast(err.message||'Impossibile completare la disconnessione. Riprova.');}};}
 applyNavigationAccess();
 checkPlatformOwner();
 $('#notifyBtn').onclick=()=>openNotifications();
 document.querySelectorAll('.navitem[data-page]').forEach(btn=>btn.onclick=()=>navigate(btn.dataset.page));
 $('#search').oninput=e=>{filter=e.target.value.trim().toLowerCase();if(page!=='overview')refresh(page);};
 navigate('overview');
}
async function checkPlatformOwner(){
 try{const {data,error}=await db.rpc('is_platform_owner');if(error||data!==true)return;platformOwner=true;const nav=$('[data-page="platform"]');if(nav){nav.hidden=false;nav.title='Console globale ORVEX';} }catch(e){platformOwner=false;}
}
function applyNavigationAccess(){
 const all=['overview','reports','sales','procurement','inventory','projects','finance','hr','documents','workflow','admin'];
 const access={owner:all,admin:all,manager:['overview','reports','sales','procurement','inventory','projects','documents','workflow'],sales:['overview','reports','sales','procurement','inventory','projects','documents','workflow'],finance:['overview','reports','sales','procurement','inventory','projects','finance','documents','workflow'],hr:['overview','projects','hr','documents','workflow'],employee:['overview','projects','workflow']};
 const allowed=access[role]||['overview','projects'];
 document.querySelectorAll('.navitem[data-page]').forEach(b=>{b.hidden=!allowed.includes(b.dataset.page)&&!(b.dataset.page==='platform'&&platformOwner);});
}
function navigate(id){
 if(id==='platform'&&!platformOwner){toast('Accesso riservato al Platform Owner.');return;}
 page=id;document.querySelectorAll('.navitem').forEach(x=>x.classList.toggle('active',x.dataset.page===id));
 document.querySelectorAll('.modulepage').forEach(x=>x.classList.toggle('active',x.id===id));
 $('#crumb').textContent=pageTitles[id]||id;$('#search').value='';filter='';refresh(id).catch(e=>toast(e.message||'Errore caricamento dati.'));
}
async function fetchRows(table,order='created_at'){
 const pageSize=1000,all=[];
 for(let offset=0; ;offset+=pageSize){
  let q=db.from(table).select('*').eq('organization_id',org.id);
  if(order)q=q.order(order,{ascending:false,nullsFirst:false});
  const {data,error}=await q.range(offset,offset+pageSize-1);
  if(error)throw error;
  const batch=data||[];all.push(...batch);
  if(batch.length<pageSize)break;
 }
 return all;
}
async function safeRows(table,order='created_at'){try{return {rows:await fetchRows(table,order),error:null};}catch(e){return {error:e.message,rows:[]};}}
function fmtCell(key,value){
 if(value===null||value===undefined||value==='')return '—';
 if(['amount','amount_paid','unit_price','cost_price','budget','total','subtotal','tax_total','unit_cost'].includes(key))return money(value);
 if(['created_at','updated_at','movement_date','expires_at','accepted_at','issue_date','order_date','expected_date','delivery_date','expected_close','due_date','start_date','hire_date','termination_date','transaction_date','read_at'].includes(key))return key.includes('_at')?new Date(value).toLocaleString('it-IT'):dateFmt(value);
 if(labels[String(value)])return labels[String(value)];
 if(typeof value==='boolean')return value?'Sì':'No';
 if(key==='file_size')return (Number(value)/1024).toFixed(1)+' KB';
 return String(value);
}
async function relationLabels(item){
 const relations=[...new Map(item.cols.filter(c=>typeof c==='object'&&c.relation).map(c=>[c.relation.table,c.relation])).values()];
 const map={};
 for(const r of relations){const data=await fetchRows(r.table,null);map[r.table]=Object.fromEntries(data.map(x=>[x.id,x[r.label]]));}
 return map;
}
async function renderConfig(item,host){
 const order=item.order===undefined?'created_at':item.order;
 const rows=await fetchRows(item.table,order);
 const maps=await relationLabels(item);
 host.innerHTML='<div class="orvcard"><div class="orvhead"><div><h2>'+esc(item.title)+'</h2><p>Record del workspace · '+rows.length+' elementi</p></div><div class="orvhead-actions">'+(item.table==='documents'?'<button class="btn primary" data-upload>Carica documento</button>':'')+(item.table==='organization_invitations'?'<button class="btn primary" data-invite>＋ Invita membro</button>':'')+(item.table==='notifications'?'<button class="btn" data-mark-all>Segna tutte come lette</button>':'')+( ['customers','suppliers','products','projects','departments'].includes(item.table)?'<button class="btn" data-template>Modello CSV</button><button class="btn" data-import>Importa CSV</button>':'')+'<button class="btn" data-export>Esporta CSV</button>'+(!item.readOnly?'<button class="btn primary" data-new>＋ Nuovo</button>':'')+'</div></div><div data-grid></div></div>';
 const grid=$('[data-grid]',host);
 const pageSize=25;let currentPage=0;
 const draw=()=>{
  const filtered=rows.filter(r=>!filter||JSON.stringify(r).toLowerCase().includes(filter));
  const pageCount=Math.max(1,Math.ceil(filtered.length/pageSize));
  currentPage=Math.min(currentPage,pageCount-1);
  const list=filtered.slice(currentPage*pageSize,(currentPage+1)*pageSize);
  if(!list.length){grid.innerHTML='<div class="orvempty">'+(filter?'Nessun risultato per questa ricerca.':'Nessun record presente. Aggiungi il primo elemento per iniziare.')+'</div>';return;}
  grid.innerHTML='<div class="orvwrap"><table class="orvtable"><thead><tr>'+item.cols.map(c=>'<th>'+esc(Array.isArray(c)?c[1]:c.label)+'</th>').join('')+(item.readOnly&&!item.download&&!item.issue&&!item.pay&&!(item.members&&['owner','admin'].includes(role))?'':'<th>Azioni</th>')+'</tr></thead><tbody>'+list.map(r=>'<tr>'+item.cols.map(c=>{const key=Array.isArray(c)?c[0]:c.key;let value=r[key];if(!Array.isArray(c)&&c.relation)value=maps[c.relation.table]?.[value]||value;const cell=fmtCell(key,value);return '<td>'+(key==='status'?'<span class="status '+(['active','posted','approved','done','fulfilled','received'].includes(String(value))?'good':['pending','draft','planned','ordered'].includes(String(value))?'warn':['rejected','cancelled','void','blocked','overdue'].includes(String(value))?'bad':'')+'">'+esc(cell)+'</span>':esc(cell))+'</td>';}).join('')+((item.readOnly&&!item.download&&!item.issue&&!item.pay&&!(item.members&&['owner','admin'].includes(role)))?'':'<td>'+(item.download?'<button data-download="'+esc(r[item.key])+'">Scarica</button>':'')+(item.members&&['owner','admin'].includes(role)?'<button data-role="'+esc(r[item.key])+'">Cambia ruolo</button><button data-remove-member="'+esc(r[item.key])+'">Rimuovi</button>':'')+(item.table==='employees'&&['owner','admin','hr'].includes(role)?'<button data-link-employee="'+esc(r[item.key])+'">Collega account</button>':'')+(item.convert&&['owner','admin','manager','sales'].includes(role)&&r.status==='accepted'?'<button data-convert="'+esc(r[item.key])+'">Crea ordine</button>':'')+(item.confirm&&['owner','admin','manager','sales'].includes(role)&&r.status==='draft'?'<button data-confirm="'+esc(r[item.key])+'">Conferma</button>':'')+(item.cancel&&['owner','admin','manager','sales'].includes(role)&&['draft','confirmed'].includes(r.status)?'<button data-cancel-order="'+esc(r[item.key])+'">Annulla ordine</button>':'')+(item.fulfill&&['owner','admin','manager','sales'].includes(role)&&['confirmed','processing'].includes(r.status)?'<button data-fulfill="'+esc(r[item.key])+'">Evadi</button>':'')+(item.invoice&&['owner','admin','finance','sales'].includes(role)&&r.status==='fulfilled'?'<button data-invoice="'+esc(r[item.key])+'">Crea fattura</button>':'')+(item.issue&&['owner','admin','finance'].includes(role)&&r.status==='draft'?'<button data-issue="'+esc(r[item.key])+'">Emetti</button>':'')+(item.pay&&['owner','admin','finance'].includes(role)&&['issued','partially_paid','overdue'].includes(r.status)?'<button data-pay="'+esc(r[item.key])+'">Registra incasso</button>':'')+(item.submit&&['owner','admin','manager','finance'].includes(role)&&r.status==='draft'?'<button data-submit-po="'+esc(r[item.key])+'">Invia ordine</button>':'')+(item.cancelPurchase&&['owner','admin','manager','finance'].includes(role)&&['draft','ordered'].includes(r.status)?'<button data-cancel-po="'+esc(r[item.key])+'">Annulla ordine</button>':'')+(item.receive&&['owner','admin','manager','finance'].includes(role)&&['ordered','partially_received'].includes(r.status)?'<button data-receive="'+esc(r[item.key])+'">Ricevi merce</button>':'')+(item.approval&&['owner','admin','manager'].includes(role)&&r.status==='pending'?'<button data-approve="'+esc(r[item.key])+'">Approva</button><button data-reject="'+esc(r[item.key])+'">Rifiuta</button>':'')+(item.readOnly?'':(item.noEdit?'':'<button data-edit="'+esc(r[item.key])+'">Modifica</button>')+(item.noDelete?'':'<button class="btn-danger" data-delete="'+esc(r[item.key])+'">Elimina</button>'))+'</td>')+'</tr>').join('')+'</tbody></table></div><div class="orvhead" style="padding-top:12px"><span class="toolbar-note">Visualizzati '+(filtered.length?currentPage*pageSize+1:0)+'–'+Math.min((currentPage+1)*pageSize,filtered.length)+' di '+filtered.length+' record</span><div class="orvhead-actions"><button class="btn" data-page-prev '+(currentPage===0?'disabled':'')+'>Precedente</button><span class="toolbar-note">Pagina '+(currentPage+1)+' / '+pageCount+'</span><button class="btn" data-page-next '+(currentPage>=pageCount-1?'disabled':'')+'>Successiva</button></div></div>';
  grid.querySelector('[data-page-prev]')?.addEventListener('click',()=>{currentPage=Math.max(0,currentPage-1);draw();});
  grid.querySelector('[data-page-next]')?.addEventListener('click',()=>{currentPage=Math.min(pageCount-1,currentPage+1);draw();});
  grid.querySelectorAll('[data-download]').forEach(b=>b.onclick=async()=>{const record=rows.find(r=>String(r[item.key])===b.dataset.download);const {data,error}=await db.storage.from('orvex-documents').createSignedUrl(record.storage_path,60);if(error)toast(error.message);else window.open(data.signedUrl,'_blank','noopener');});
  grid.querySelectorAll('[data-role]').forEach(b=>b.onclick=()=>editMemberRole(b.dataset.role));
  grid.querySelectorAll('[data-link-employee]').forEach(b=>b.onclick=async()=>{
   const email=prompt('Inserisci l’email esatta dell’utente già presente nel workspace:');
   if(!email||!email.trim())return;
   b.disabled=true;
   const {error}=await db.rpc('link_employee_account',{p_employee_id:b.dataset.linkEmployee,p_email:email.trim()});
   if(error){toast(error.message);b.disabled=false;return;}
   toast('Account collegato al profilo dipendente.');
   await refresh(page);
  });
  grid.querySelectorAll('[data-remove-member]').forEach(b=>b.onclick=async()=>{if(!confirm('Rimuovere questo membro dal workspace? Le sessioni esistenti non vengono automaticamente revocate.'))return;const target=rows.find(r=>String(r.id)===b.dataset.removeMember);const {error}=await db.rpc('remove_organization_member',{p_member_id:b.dataset.removeMember});if(error)toast(error.message);else if(target?.user_id===user.id){await db.auth.signOut();location.reload();}else{toast('Membro rimosso dal workspace.');await refresh(page);}});
  grid.querySelectorAll('[data-convert]').forEach(b=>b.onclick=async()=>{if(!confirm('Convertire il preventivo accettato in un ordine di vendita?'))return;const {data,error}=await db.rpc('create_sales_order_from_quote',{p_quote_id:b.dataset.convert});if(error)toast(error.message);else{toast('Ordine creato: '+data);await refresh(page);}});
  grid.querySelectorAll('[data-confirm]').forEach(b=>b.onclick=async()=>{if(!confirm('Confermare questo ordine? Le righe non saranno più modificabili.'))return;const {error}=await db.rpc('confirm_sales_order',{p_order_id:b.dataset.confirm});if(error)toast(error.message);else{toast('Ordine confermato.');await refresh(page);}});
  grid.querySelectorAll('[data-cancel-order]').forEach(b=>b.onclick=async()=>{if(!confirm('Annullare questo ordine?'))return;const {error}=await db.rpc('cancel_sales_order',{p_order_id:b.dataset.cancelOrder});if(error)toast(error.message);else{toast('Ordine annullato.');await refresh(page);}});
  grid.querySelectorAll('[data-fulfill]').forEach(b=>b.onclick=()=>fulfillOrder(b.dataset.fulfill));
  grid.querySelectorAll('[data-invoice]').forEach(b=>b.onclick=async()=>{if(!confirm('Creare una fattura gestionale dall’ordine evaso?'))return;const {data,error}=await db.rpc('create_invoice_from_order',{p_order_id:b.dataset.invoice});if(error)toast(error.message);else{toast('Bozza fattura creata: '+data);await refresh(page);}});
  grid.querySelectorAll('[data-issue]').forEach(b=>b.onclick=async()=>{if(!confirm('Emettere la fattura? Dopo l’emissione le righe non saranno più modificabili.'))return;const {error}=await db.rpc('issue_sales_invoice',{p_invoice_id:b.dataset.issue});if(error)toast(error.message);else{toast('Fattura emessa.');await refresh(page);}});
  grid.querySelectorAll('[data-pay]').forEach(b=>b.onclick=()=>recordInvoicePayment(b.dataset.pay));
  grid.querySelectorAll('[data-submit-po]').forEach(b=>b.onclick=async()=>{if(!confirm('Inviare l’ordine al fornitore? Le righe saranno bloccate.'))return;const {error}=await db.rpc('submit_purchase_order',{p_order_id:b.dataset.submitPo});if(error)toast(error.message);else{toast('Ordine acquisto inviato.');await refresh(page);}});
  grid.querySelectorAll('[data-cancel-po]').forEach(b=>b.onclick=async()=>{if(!confirm('Annullare l’ordine di acquisto?'))return;const {error}=await db.rpc('cancel_purchase_order',{p_order_id:b.dataset.cancelPo});if(error)toast(error.message);else{toast('Ordine acquisto annullato.');await refresh(page);}});
  grid.querySelectorAll('[data-receive]').forEach(b=>b.onclick=()=>receivePurchaseOrder(b.dataset.receive));
  grid.querySelectorAll('[data-approve]').forEach(b=>b.onclick=()=>decideApproval(b.dataset.approve,'approved'));
  grid.querySelectorAll('[data-reject]').forEach(b=>b.onclick=()=>decideApproval(b.dataset.reject,'rejected'));
  grid.querySelectorAll('[data-edit]').forEach(b=>b.onclick=()=>openEditor(item,rows.find(r=>String(r[item.key])===b.dataset.edit),async()=>{await refresh(page);}));
  grid.querySelectorAll('[data-delete]').forEach(b=>b.onclick=async()=>{if(!confirm('Eliminare definitivamente questo record?'))return;const {error}=await db.from(item.table).delete().eq(item.key,b.dataset.delete).eq('organization_id',org.id);if(error){toast(error.message);return;}toast('Record eliminato.');await refresh(page);});
 };
 draw();
 $('[data-new]',host)?.addEventListener('click',()=>openEditor(item,null,async()=>refresh(page)));
 $('[data-export]',host)?.addEventListener('click',()=>{
  const headers=item.cols.map(col=>Array.isArray(col)?col[1]:col.label);
  const matrix=rows.map(row=>item.cols.map(col=>{const key=Array.isArray(col)?col[0]:col.key;let value=row[key];if(!Array.isArray(col)&&col.relation)value=maps[col.relation.table]?.[value]||value;return value===null||value===undefined?'':typeof value==='object'?JSON.stringify(value):value;}));
  const quote=value=>{let s=String(value??'');if(typeof value==='string'&&/^[=+\-@]/.test(s))s="'"+s;return '"'+s.replace(/"/g,'""')+'"';};
  const csv='\ufeff'+[headers,...matrix].map(line=>line.map(quote).join(';')).join('\r\n');
  const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));
  const link=document.createElement('a');link.href=url;link.download=item.table+'-'+new Date().toISOString().slice(0,10)+'.csv';document.body.appendChild(link);link.click();link.remove();setTimeout(()=>URL.revokeObjectURL(url),1000);
 });

 $('[data-template]',host)?.addEventListener('click',()=>downloadCsvTemplate(item));
 $('[data-import]',host)?.addEventListener('click',()=>importCsv(item,rows));
 $('[data-upload]',host)?.addEventListener('click',()=>uploadDocument());
 $('[data-invite]',host)?.addEventListener('click',()=>inviteMember());
 $('[data-mark-all]',host)?.addEventListener('click',async()=>{const {error}=await db.from('notifications').update({read_at:new Date().toISOString()}).eq('organization_id',org.id).eq('user_id',user.id).is('read_at',null);if(error)toast(error.message);else{toast('Notifiche aggiornate.');refresh(page);}});
}
function downloadCsvTemplate(item){
 const fields=item.fields.filter(f=>!['id','organization_id','created_at','updated_at'].includes(f.name)&&f.type!=='relation');
 const headers=fields.map(f=>f.name);
 const csv='\ufeff'+headers.map(x=>'"'+x.replace(/"/g,'""')+'"').join(';')+'\r\n';
 const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));
 const link=document.createElement('a');link.href=url;link.download='orvex-'+item.table+'-template.csv';document.body.appendChild(link);link.click();link.remove();setTimeout(()=>URL.revokeObjectURL(url),1000);
}
function parseCsvText(text){
 const first=(text.split(/\r?\n/,1)[0]||'');
 const delimiter=(first.match(/;/g)||[]).length>(first.match(/,/g)||[]).length?';':',';
 const out=[];let row=[],cell='',quoted=false;
 for(let i=0;i<text.length;i++){
  const ch=text[i];
  if(quoted){if(ch==='"'&&text[i+1]==='"'){cell+='"';i++;}else if(ch==='"')quoted=false;else cell+=ch;}
  else if(ch==='"')quoted=true;
  else if(ch===delimiter){row.push(cell);cell='';}
  else if(ch==='\n'){row.push(cell.replace(/\r$/,''));if(row.some(v=>v.trim()!==''))out.push(row);row=[];cell='';}
  else cell+=ch;
 }
 if(quoted)throw new Error('CSV non valido: virgolette non chiuse.');
 row.push(cell.replace(/\r$/,''));if(row.some(v=>v.trim()!==''))out.push(row);
 if(!out.length)throw new Error('Il file CSV è vuoto.');
 const headers=out.shift().map(x=>x.replace(/^\uFEFF/,'').trim());
 if(headers.some(x=>!x))throw new Error('Il CSV contiene intestazioni vuote.');
 if(new Set(headers.map(x=>x.toLowerCase())).size!==headers.length)throw new Error('Il CSV contiene intestazioni duplicate.');
 return {headers,records:out.map(values=>Object.fromEntries(headers.map((h,i)=>[h,(values[i]??'').trim()])))};
}
async function importCsv(item,existingRows){
 const allowed=['customers','suppliers','products','projects','departments'];
 if(!allowed.includes(item.table)){toast('Importazione non disponibile per questa tabella.');return;}
 const picker=document.createElement('input');picker.type='file';picker.accept='.csv,text/csv';picker.hidden=true;document.body.appendChild(picker);
 picker.onchange=async()=>{
  try{
   const file=picker.files?.[0];if(!file)return;
   if(file.size>5*1024*1024)throw new Error('Il file supera il limite di 5 MB.');
   const parsed=parseCsvText(await file.text());
   const fields=item.fields.filter(f=>!['id','organization_id','created_at','updated_at'].includes(f.name));
   const normalized=x=>String(x).trim().toLowerCase().replace(/[\s_\-./()€]+/g,'');
   const fieldByHeader=new Map();
   for(const f of fields){fieldByHeader.set(normalized(f.name),f);fieldByHeader.set(normalized(f.label),f);}
   for(const c of item.cols){const key=Array.isArray(c)?c[0]:c.key;const label=Array.isArray(c)?c[1]:c.label;const f=fields.find(x=>x.name===key);if(f)fieldByHeader.set(normalized(label),f);}
   const mapped=parsed.headers.map(h=>fieldByHeader.get(normalized(h))||null);
   if(!mapped.some(Boolean))throw new Error('Nessuna colonna riconosciuta. Usa le intestazioni del modello CSV.');
   const recognized=new Set(mapped.filter(Boolean).map(f=>f.name));
   const missing=fields.filter(f=>f.required&&!recognized.has(f.name));
   if(missing.length)throw new Error('Colonne obbligatorie mancanti: '+missing.map(f=>f.label).join(', ')+'.');
   const prepared=[],issues=[];
   parsed.records.forEach((record,index)=>{
    const value={},errors=[];
    fields.forEach(f=>{
     const h=parsed.headers.find((header,i)=>mapped[i]?.name===f.name);
     if(!h)return;
     let v=record[h];
     if(v===''){if(f.required)errors.push(f.label+' obbligatorio');return;}
     if(f.type==='relation'){errors.push(f.label+': importa prima i record collegati e selezionali manualmente');return;}
     if(f.type==='number'){v=Number(v.replace(',','.'));if(!Number.isFinite(v))errors.push(f.label+': numero non valido');else value[f.name]=v;}
     else if(f.type==='boolean'){const flag=v.toLowerCase();if(['true','1','si','sì','yes'].includes(flag))value[f.name]=true;else if(['false','0','no'].includes(flag))value[f.name]=false;else errors.push(f.label+': usa sì/no o true/false');}
     else if(f.type==='select'){const selected=f.options.includes(v)?v:f.options.find(option=>String(labels[option]||option).toLowerCase()===v.toLowerCase());if(!selected)errors.push(f.label+': valore non ammesso ('+v+')');else value[f.name]=selected;}
     else if(f.type==='email'){if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v))errors.push(f.label+': email non valida');else value[f.name]=v;}
     else if(f.type==='date'){let match=/^(\d{4})-(\d{2})-(\d{2})$/.exec(v);if(!match){const local=/^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(v);if(local)match=[v,local[3],local[2].padStart(2,'0'),local[1].padStart(2,'0')];}const date=match?new Date(Number(match[1]),Number(match[2])-1,Number(match[3])):null;if(!match||date.getFullYear()!==Number(match[1])||date.getMonth()!==Number(match[2])-1||date.getDate()!==Number(match[3]))errors.push(f.label+': usa una data valida in formato AAAA-MM-GG o GG/MM/AAAA');else value[f.name]=match[1]+'-'+match[2]+'-'+match[3];}
     else value[f.name]=v;
    });
    if(errors.length)issues.push({line:index+2,errors});
    else prepared.push({line:index+2,value});
   });
   const duplicateKey=item.table==='customers'?'email':item.table==='products'?'sku':item.table==='suppliers'?'tax_id':null;
   const existingKeys=new Set(duplicateKey?existingRows.map(r=>String(r[duplicateKey]||'').trim().toLowerCase()).filter(Boolean):[]);
   const seen=new Set(),ready=[],duplicates=[];
   for(const record of prepared){
    const key=duplicateKey?String(record.value[duplicateKey]||'').trim().toLowerCase():'';
    if(key&&(existingKeys.has(key)||seen.has(key))){duplicates.push(record.line);continue;}
    if(key)seen.add(key);ready.push(record);
   }
   const back=document.createElement('div');back.className='modal-back';
   const sample=ready.slice(0,8).map(x=>'<tr><td>'+x.line+'</td>'+fields.filter(f=>recognized.has(f.name)).slice(0,4).map(f=>'<td>'+esc(x.value[f.name]??'—')+'</td>').join('')+'</tr>').join('');
   back.innerHTML='<div class="modal"><h2>Anteprima importazione · '+esc(item.title)+'</h2><p class="hint">File: '+esc(file.name)+' · '+parsed.records.length+' righe lette. Nessun dato è stato ancora modificato.</p><div class="orvwrap"><table class="orvtable"><tbody><tr><th>Pronte</th><td>'+ready.length+'</td><th>Duplicati saltati</th><td>'+duplicates.length+'</td><th>Errori</th><td>'+issues.length+'</td></tr></tbody></table></div><p class="hint">Anteprima delle prime righe valide (massimo 8).</p><div class="orvwrap"><table class="orvtable"><thead><tr><th>Riga</th>'+fields.filter(f=>recognized.has(f.name)).slice(0,4).map(f=>'<th>'+esc(f.label)+'</th>').join('')+'</tr></thead><tbody>'+sample+'</tbody></table></div>'+(issues.length?'<details style="margin-top:12px"><summary>Dettaglio errori ('+issues.length+')</summary><div class="hint">'+issues.slice(0,20).map(x=>'Riga '+x.line+': '+esc(x.errors.join('; '))).join('<br>')+'</div></details>':'')+(duplicates.length?'<p class="hint">'+duplicates.length+' righe duplicate identificate tramite '+esc(duplicateKey||'controllo')+' e non verranno importate.</p>':'')+'<div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="button" class="btn primary" data-confirm '+(!ready.length?'disabled':'')+'>Importa '+ready.length+' record</button></div><div class="error" data-import-error></div></div>';
   document.body.appendChild(back);
   $('[data-cancel]',back).onclick=()=>back.remove();
   $('[data-confirm]',back).onclick=async()=>{
    const btn=$('[data-confirm]',back);btn.disabled=true;btn.textContent='Importazione…';
    try{
     let inserted=0;
     for(let i=0;i<ready.length;i+=100){
      const batch=ready.slice(i,i+100).map(x=>({...x.value,organization_id:org.id}));
      const {error}=await db.from(item.table).insert(batch);if(error)throw error;inserted+=batch.length;
     }
     back.remove();toast('Importati '+inserted+' record. Duplicati: '+duplicates.length+'. Righe con errori: '+issues.length+'.');await refresh(page);
    }catch(error){$('[data-import-error]',back).textContent='Importazione interrotta: '+error.message+' I batch già confermati potrebbero essere stati salvati. Non ripetere automaticamente il caricamento: chiudi questa finestra, aggiorna la lista e verifica i record prima di un nuovo tentativo.';btn.disabled=true;btn.textContent='Importazione interrotta · verifica i dati';}
   };
  }catch(error){toast(error.message||'Errore lettura CSV.');}
  finally{picker.remove();}
 };
 picker.click();
}
async function openEditor(item,row,onDone){
 const back=document.createElement('div');back.className='modal-back';
 const inputs=[];
 for(const f of item.fields){
  let value=row?.[f.name]??'';
  if(f.type==='relation'){
   let data;try{data=await fetchRows(f.relation.table,null);}catch(error){toast(error.message);return;}
   inputs.push('<div class="form-field"><label>'+esc(f.label)+(f.required?' *':'')+'</label><select name="'+f.name+'" '+(f.required?'required':'')+'><option value="">— Seleziona —</option>'+data.map(x=>'<option value="'+esc(x.id)+'" '+(value===x.id?'selected':'')+'>'+esc(x[f.relation.label])+'</option>').join('')+'</select></div>');
  }else if(f.type==='select'){
   inputs.push('<div class="form-field"><label>'+esc(f.label)+(f.required?' *':'')+'</label><select name="'+f.name+'" '+(f.required?'required':'')+'><option value="">— Seleziona —</option>'+f.options.map(x=>'<option value="'+x+'" '+(value===x?'selected':'')+'>'+esc(labels[x]||x)+'</option>').join('')+'</select></div>');
  }else if(f.type==='textarea'){
   inputs.push('<div class="form-field full"><label>'+esc(f.label)+'</label><textarea name="'+f.name+'">'+esc(value)+'</textarea></div>');
  }else if(f.type==='boolean'){
   inputs.push('<div class="form-field"><label>'+esc(f.label)+'</label><select name="'+f.name+'"><option value="false" '+(!value?'selected':'')+'>No</option><option value="true" '+(value?'selected':'')+'>Sì</option></select></div>');
  }else{
   const typ=f.type==='number'?'number':f.type;
   inputs.push('<div class="form-field"><label>'+esc(f.label)+(f.required?' *':'')+'</label><input name="'+f.name+'" type="'+typ+'" '+(f.required?'required':'')+(f.type==='number'?' step="0.001"':'')+' value="'+esc(value)+'"></div>');
  }
 }
 back.innerHTML='<div class="modal"><h2>'+(row?'Modifica · ':'Nuovo · ')+esc(item.title)+'</h2><p class="hint">I dati vengono salvati nel workspace '+esc(org.name)+'. I permessi vengono verificati dal database.</p><form id="record-form"><div class="form-grid">'+inputs.join('')+'</div><div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="submit" class="btn primary" data-save>Salva record</button></div><div class="error" id="form-error"></div></form></div>';
 document.body.appendChild(back);$('[data-cancel]',back).onclick=()=>back.remove();
 $('#record-form',back).onsubmit=async e=>{
  e.preventDefault();const btn=$('[data-save]',back);btn.disabled=true;btn.textContent='Salvataggio…';
  try{
   const raw=Object.fromEntries(new FormData(e.currentTarget).entries()),values={};
   for(const f of item.fields){let v=raw[f.name];if(v===''||v===undefined)v=null;else if(f.type==='number')v=Number(v);else if(f.type==='boolean')v=v==='true';values[f.name]=v;}
   if(item.rpc==='post_stock_movement'){
    const {error}=await db.rpc('post_stock_movement',{p_product_id:values.product_id,p_warehouse_id:values.warehouse_id,p_movement_type:values.movement_type,p_quantity:values.quantity,p_unit_cost:values.unit_cost||0,p_reason:values.reason});
    if(error)throw error;
   }else if(item.singleton){
    values.organization_id=org.id;const {error}=await db.from(item.table).upsert(values,{onConflict:'organization_id'});if(error)throw error;
   }else{
    values.organization_id=org.id;
    if(item.table==='deals')values.owner_user_id=user.id;
    if(item.table==='approval_requests')values.requested_by=user.id;
    if(['finance_transactions','sales_quotes','sales_orders','purchase_orders'].includes(item.table))values.created_by=user.id;
    let q=row?db.from(item.table).update(values).eq(item.key,row[item.key]).eq('organization_id',org.id):db.from(item.table).insert(values);
    const {error}=await q;if(error)throw error;
   }
   back.remove();toast('Salvataggio completato.');await onDone();
  }catch(err){$('#form-error',back).textContent=err.message||'Errore durante il salvataggio.';btn.disabled=false;btn.textContent='Salva record';}
 };
}
async function editMemberRole(memberId){
 const {data:member,error}=await db.from('organization_members').select('id,user_id,role,email').eq('id',memberId).eq('organization_id',org.id).single();
 if(error){toast(error.message);return;}
 const options=role==='owner'?['owner','admin','manager','finance','sales','hr','employee']:['manager','finance','sales','hr','employee'];
 const back=document.createElement('div');back.className='modal-back';
 back.innerHTML='<div class="modal"><h2>Modifica ruolo membro</h2><p class="hint">'+esc(member.email||member.user_id)+'</p><form id="role-form"><label>Ruolo</label><select name="role">'+options.map(x=>'<option value="'+x+'" '+(member.role===x?'selected':'')+'>'+esc(labels[x]||x)+'</option>').join('')+'</select><div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="submit" class="btn primary" data-save>Salva ruolo</button></div><div class="error" id="role-error"></div></form></div>';
 document.body.appendChild(back);$('[data-cancel]',back).onclick=()=>back.remove();
 $('#role-form',back).onsubmit=async e=>{e.preventDefault();const btn=$('[data-save]',back);btn.disabled=true;try{const {error}=await db.rpc('update_member_role',{p_member_id:memberId,p_role:new FormData(e.currentTarget).get('role')});if(error)throw error;back.remove();if(member.user_id===user.id){const mine=memberships.find(m=>m.organization_id===org.id);if(mine)mine.role=new FormData(e.currentTarget).get('role');role=mine?.role||role;$('#role-label').textContent=labels[role]||role;applyNavigationAccess();}toast('Ruolo aggiornato.');await refresh(page);}catch(err){$('#role-error',back).textContent=err.message;btn.disabled=false;}};
}
async function recordInvoicePayment(invoiceId){
 const back=document.createElement('div');back.className='modal-back';
 back.innerHTML='<div class="modal"><h2>Registra incasso</h2><p class="hint">Il pagamento aggiorna il saldo fattura e crea un movimento finanziario registrato.</p><form id="payment-form"><label>Importo (€)</label><input name="amount" type="number" min="0.01" step="0.01" required><label>Data pagamento</label><input name="payment_date" type="date" value="'+new Date().toISOString().slice(0,10)+'" required><label>Metodo</label><select name="payment_method"><option value="bank_transfer">Bonifico</option><option value="cash">Contanti</option><option value="card">Carta</option><option value="direct_debit">Addebito diretto</option><option value="other">Altro</option></select><label>Riferimento</label><input name="reference" type="text"><div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="submit" class="btn primary" data-save>Registra incasso</button></div><div class="error" id="payment-error"></div></form></div>';
 document.body.appendChild(back);$('[data-cancel]',back).onclick=()=>back.remove();
 $('#payment-form',back).onsubmit=async e=>{e.preventDefault();const btn=$('[data-save]',back);btn.disabled=true;try{const form=new FormData(e.currentTarget);const {error}=await db.rpc('record_invoice_payment',{p_invoice_id:invoiceId,p_amount:Number(form.get('amount')),p_payment_date:form.get('payment_date'),p_payment_method:form.get('payment_method'),p_reference:form.get('reference')||null});if(error)throw error;back.remove();toast('Incasso registrato e riconciliato nel registro finanziario.');await refresh(page);}catch(err){$('#payment-error',back).textContent=err.message;btn.disabled=false;}};
}
async function fulfillOrder(orderId){
 const {data:warehouses,error}=await db.from('warehouses').select('id,name').eq('organization_id',org.id).eq('active',true);
 if(error){toast(error.message);return;}if(!warehouses?.length){toast('Crea prima un magazzino attivo.');return;}
 const back=document.createElement('div');back.className='modal-back';
 back.innerHTML='<div class="modal"><h2>Evadi ordine di vendita</h2><p class="hint">L’evasione scarica le quantità dal magazzino, aggiorna lo stato dell’ordine e crea un movimento finanziario in bozza da incassare.</p><form id="fulfill-form"><label>Magazzino di prelievo</label><select name="warehouse_id" required>'+warehouses.map(w=>'<option value="'+esc(w.id)+'">'+esc(w.name)+'</option>').join('')+'</select><div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="submit" class="btn primary" data-save>Conferma evasione</button></div><div class="error" id="fulfill-error"></div></form></div>';
 document.body.appendChild(back);$('[data-cancel]',back).onclick=()=>back.remove();
 $('#fulfill-form',back).onsubmit=async e=>{e.preventDefault();const btn=$('[data-save]',back);btn.disabled=true;try{const {error}=await db.rpc('fulfill_sales_order',{p_order_id:orderId,p_warehouse_id:new FormData(e.currentTarget).get('warehouse_id')});if(error)throw error;back.remove();toast('Ordine evaso. Magazzino e finanza aggiornati.');await refresh(page);}catch(err){$('#fulfill-error',back).textContent=err.message;btn.disabled=false;}};
}
async function receivePurchaseOrder(orderId){
 const [{data:warehouses,error:we},{data:lines,error:le}]=await Promise.all([
  db.from('warehouses').select('id,name').eq('organization_id',org.id).eq('active',true),
  db.from('purchase_order_items').select('id,description,product_id,quantity,received_quantity').eq('organization_id',org.id).eq('purchase_order_id',orderId)
 ]);
 if(we||le){toast((we||le).message);return;}if(!warehouses?.length){toast('Crea prima un magazzino attivo.');return;}
 const open=lines.filter(x=>x.product_id&&Number(x.quantity)>Number(x.received_quantity));
 if(!open.length){toast('Nessuna riga disponibile da ricevere. Verifica che le righe siano collegate a un prodotto.');return;}
 const back=document.createElement('div');back.className='modal-back';
 back.innerHTML='<div class="modal"><h2>Ricezione merce</h2><p class="hint">Indica le quantità ricevute per ogni riga. Le giacenze saranno aggiornate in modo atomico e non sarà possibile ricevere più del residuo.</p><form id="receive-form"><label>Magazzino di destinazione</label><select name="warehouse_id" required>'+warehouses.map(w=>'<option value="'+esc(w.id)+'">'+esc(w.name)+'</option>').join('')+'</select><div class="orvwrap" style="margin-top:16px"><table class="orvtable"><thead><tr><th>Articolo</th><th>Residuo</th><th>Ricevuto ora</th></tr></thead><tbody>'+open.map(x=>'<tr><td>'+esc(x.description)+'</td><td>'+Number(x.quantity-x.received_quantity)+'</td><td><input style="width:100px" type="number" min="0" max="'+Number(x.quantity-x.received_quantity)+'" step="0.001" name="'+esc(x.id)+'" value="0"></td></tr>').join('')+'</tbody></table></div><div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="submit" class="btn primary" data-save>Conferma ricezione</button></div><div class="error" id="receive-error"></div></form></div>';
 document.body.appendChild(back);$('[data-cancel]',back).onclick=()=>back.remove();
 $('#receive-form',back).onsubmit=async e=>{e.preventDefault();const btn=$('[data-save]',back);btn.disabled=true;try{const form=new FormData(e.currentTarget);const p_lines=open.map(x=>({item_id:x.id,quantity:Number(form.get(x.id)||0)})).filter(x=>x.quantity>0);if(!p_lines.length)throw new Error('Inserisci almeno una quantità ricevuta.');const {error}=await db.rpc('receive_purchase_order',{p_order_id:orderId,p_warehouse_id:form.get('warehouse_id'),p_lines});if(error)throw error;back.remove();toast('Ricezione registrata. Giacenze aggiornate.');await refresh(page);}catch(err){$('#receive-error',back).textContent=err.message;btn.disabled=false;}};
}
async function decideApproval(requestId,decision){
 const note=prompt(decision==='approved'?'Nota (facoltativa) per approvare:':'Motivo del rifiuto:','');
 if(note===null)return;
 const {error}=await db.rpc('decide_approval_request',{p_request_id:requestId,p_decision:decision,p_note:note});
 if(error)toast(error.message);else{toast(decision==='approved'?'Richiesta approvata.':'Richiesta rifiutata.');await refresh(page);}
}
async function uploadDocument(){
 const back=document.createElement('div');back.className='modal-back';
 back.innerHTML='<div class="modal"><h2>Carica documento</h2><p class="hint">File privati, associati al workspace. Massimo 20 MB; PDF, immagini, TXT, DOCX e XLSX.</p><form id="doc-form"><div class="form-field"><label>Titolo</label><input name="title" required maxlength="180"></div><div class="form-field"><label>Tipo documento</label><select name="document_type"><option value="other">Altro</option><option value="contract">Contratto</option><option value="quote">Preventivo</option><option value="order">Ordine</option><option value="invoice">Fattura</option><option value="receipt">Ricevuta</option><option value="policy">Policy</option></select></div><div class="form-field"><label>File</label><input name="file" type="file" required accept=".pdf,.png,.jpg,.jpeg,.webp,.txt,.docx,.xlsx"></div><div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="submit" class="btn primary" data-save>Carica</button></div><div class="error" id="doc-error"></div></form></div>';
 document.body.appendChild(back);$('[data-cancel]',back).onclick=()=>back.remove();
 $('#doc-form',back).onsubmit=async e=>{e.preventDefault();const btn=$('[data-save]',back);btn.disabled=true;try{const form=new FormData(e.currentTarget),file=form.get('file');if(!file||!file.size)throw new Error('Seleziona un file.');if(file.size>20*1024*1024)throw new Error('Il file supera il limite di 20 MB.');const path=org.id+'/'+Date.now()+'-'+file.name.replace(/[^a-zA-Z0-9._-]/g,'_');const {error:upError}=await db.storage.from('orvex-documents').upload(path,file,{upsert:false,contentType:file.type||'application/octet-stream'});if(upError)throw upError;const {error}=await db.from('documents').insert({organization_id:org.id,title:form.get('title'),document_type:form.get('document_type'),storage_path:path,mime_type:file.type,file_size:file.size,uploaded_by:user.id});if(error){await db.storage.from('orvex-documents').remove([path]);throw error;}back.remove();toast('Documento caricato in archivio.');await refresh(page);}catch(err){$('#doc-error',back).textContent=err.message;btn.disabled=false;}};
}
async function inviteMember(){
 const roleOptions=(role==='owner'?['employee','sales','finance','hr','manager','admin']:['employee','sales','finance','hr','manager']).map(x=>'<option value="'+x+'">'+esc(labels[x]||x)+'</option>').join('');
 const back=document.createElement('div');back.className='modal-back';
 back.innerHTML='<div class="modal"><h2>Invita un membro</h2><p class="hint">Genera un link di invito valido 7 giorni. Condividilo solo con la persona indicata: l’accesso è vincolato alla sua email.</p><form id="invite-form"><div class="form-field"><label>Email aziendale</label><input name="email" type="email" required></div><div class="form-field"><label>Ruolo</label><select name="role">'+roleOptions+'</select></div><div class="modal-foot"><button type="button" class="btn" data-cancel>Annulla</button><button type="submit" class="btn primary" data-save>Genera invito</button></div><div id="invite-result"></div><div class="error" id="invite-error"></div></form></div>';
 document.body.appendChild(back);$('[data-cancel]',back).onclick=()=>back.remove();
 $('#invite-form',back).onsubmit=async e=>{e.preventDefault();const btn=$('[data-save]',back);btn.disabled=true;try{const form=new FormData(e.currentTarget);const {data,error}=await db.rpc('create_org_invitation',{p_org_id:org.id,p_email:form.get('email'),p_role:form.get('role')});if(error)throw error;const url=location.origin+location.pathname+'?invite='+data;$('#invite-result').innerHTML='<p class="hint">Link creato. Invialo al destinatario, che dovrà registrarsi o accedere con la stessa email.</p><textarea id="invite-url" readonly style="width:100%;min-height:74px;background:#0b1422;color:#fff;border:1px solid #2b3b52;border-radius:8px;padding:10px">'+esc(url)+'</textarea><button type="button" class="btn primary" id="copy-invite">Copia link</button>';$('#copy-invite').onclick=async()=>{try{await navigator.clipboard.writeText(url);toast('Link copiato.');}catch{ $('#invite-url').select();document.execCommand('copy');toast('Link copiato.');}};btn.textContent='Invito generato';}catch(err){$('#invite-error').textContent=err.message;btn.disabled=false;}};
}
async function openNotifications(){
 try{const rows=await fetchRows('notifications','created_at');const own=rows.filter(x=>x.user_id===user.id);const unread=own.filter(x=>!x.read_at);if(!own.length){toast('Non ci sono notifiche.');return;}const back=document.createElement('div');back.className='modal-back';back.innerHTML='<div class="modal"><h2>Notifiche</h2><p class="hint">'+unread.length+' notifiche non lette</p><div>'+own.slice(0,30).map(n=>'<div class="orvcard" style="margin:8px 0"><b>'+esc(n.title)+'</b><p class="hint">'+esc(n.body||'')+'</p><small class="toolbar-note">'+new Date(n.created_at).toLocaleString('it-IT')+'</small>'+(n.read_at?'':' <button class="btn" data-read="'+n.id+'">Segna letta</button>')+'</div>').join('')+'</div><div class="modal-foot"><button class="btn" data-close>Chiudi</button></div></div>';document.body.appendChild(back);$('[data-close]',back).onclick=()=>back.remove();back.querySelectorAll('[data-read]').forEach(b=>b.onclick=async()=>{const {error}=await db.from('notifications').update({read_at:new Date().toISOString()}).eq('id',b.dataset.read).eq('user_id',user.id);if(error)toast(error.message);else{b.parentElement.remove();toast('Notifica aggiornata.');}});}catch(e){toast(e.message);}
}
async function renderReports(){
 const host=$('#reports');
 const today=new Date(),start=new Date(today);start.setDate(start.getDate()-29);
 const iso=d=>{const x=new Date(d.getTime()-d.getTimezoneOffset()*60000);return x.toISOString().slice(0,10);};
 host.innerHTML='<div class="module-intro"><div class="eyebrow">ORVEX BUSINESS INTELLIGENCE</div><h1 class="h1">Analisi e report</h1><div class="sub">Indicatori operativi basati sui dati registrati nel workspace. I movimenti finanziari sono gestionali e non costituiscono contabilità fiscale.</div></div><div class="orvcard"><div class="orvhead"><div><h2>Periodo di analisi</h2><p>Seleziona un intervallo per vendite, acquisti e movimenti finanziari.</p></div><div class="orvhead-actions"><label class="toolbar-note">Dal <input id="report-from" type="date" value="'+iso(start)+'"></label><label class="toolbar-note">Al <input id="report-to" type="date" value="'+iso(today)+'"></label><button class="btn primary" id="report-refresh">Aggiorna report</button><button class="btn" id="report-export">Esporta CSV</button></div></div><div id="report-content"><div class="orvempty">Caricamento report…</div></div></div>';
 const load=async()=>{
  const from=$('#report-from').value,to=$('#report-to').value;
  if(!from||!to||from>to){toast('Intervallo date non valido.');return;}
  const result=await Promise.all([
   safeRows('sales_orders','order_date'),
   safeRows('finance_transactions','transaction_date'),
   safeRows('deals','created_at'),
   safeRows('purchase_orders','order_date'),
   safeRows('products','updated_at'),
   safeRows('customers','created_at')
  ]);
  const [ordersR,financeR,dealsR,purchasesR,productsR,customersR]=result;
  const inRange=(v)=>{const d=String(v||'').slice(0,10);return d&&d>=from&&d<=to;};
  const orders=ordersR.rows.filter(x=>inRange(x.order_date));
  const tx=financeR.rows.filter(x=>inRange(x.transaction_date)&&x.status==='posted');
  const deals=dealsR.rows.filter(x=>!['won','lost'].includes(x.stage));
  const purchases=purchasesR.rows.filter(x=>inRange(x.order_date));
  const products=productsR.rows;
  const customers=Object.fromEntries(customersR.rows.map(x=>[x.id,x.name]));
  const totalOrders=orders.reduce((a,x)=>a+Number(x.total||0),0);
  const income=tx.filter(x=>x.kind==='income').reduce((a,x)=>a+Number(x.amount||0),0);
  const expense=tx.filter(x=>x.kind==='expense').reduce((a,x)=>a+Number(x.amount||0),0);
  const pipeline=deals.reduce((a,x)=>a+Number(x.amount||0),0);
  const lowStock=products.filter(x=>x.stock_min!==null&&x.stock_min!==undefined&&Number(x.stock_qty||0)<=Number(x.stock_min));
  const endMonth=new Date(to+'T12:00:00'),monthly=[];
  for(let n=5;n>=0;n--){const d=new Date(endMonth.getFullYear(),endMonth.getMonth()-n,1);monthly.push({key:d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0'),label:d.toLocaleDateString('it-IT',{month:'short',year:'2-digit'}),sales:0,income:0,expense:0});}
  orders.forEach(x=>{const m=monthly.find(v=>v.key===String(x.order_date||'').slice(0,7));if(m)m.sales+=Number(x.total||0);});
  tx.forEach(x=>{const m=monthly.find(v=>v.key===String(x.transaction_date||'').slice(0,7));if(m)m[x.kind]+=Number(x.amount||0);});
  const chartMax=Math.max(1,...monthly.flatMap(m=>[m.sales,m.income,m.expense]));
  const chartBars=monthly.map((m,i)=>{const x=18+i*108;return [[m.sales,'#7894ff',0],[m.income,'#42d6a1',25],[m.expense,'#eabf71',50]].map(([v,color,offset])=>{const h=Math.max(1,Number(v)/chartMax*112);return '<rect x="'+(x+offset)+'" y="'+(130-h)+'" width="18" height="'+h+'" rx="3" fill="'+color+'"/>';}).join('')+'<text x="'+(x+34)+'" y="151" fill="#8290a7" font-size="10" text-anchor="middle">'+esc(m.label)+'</text>';}).join('');
  const cards=[
   ['Ordini vendita',orders.length, money(totalOrders)+' valore ordini nel periodo'],
   ['Entrate registrate',financeR.error?'—':money(income),'Movimenti in stato registrato'],
   ['Uscite registrate',financeR.error?'—':money(expense),'Movimenti in stato registrato'],
   ['Pipeline aperta',money(pipeline),deals.length+' opportunità aperte']
  ];
  const errors=result.filter(x=>x.error).map(x=>x.error);
  const categoryTotals={};
  tx.forEach(x=>{const k=(x.kind==='income'?'Entrata · ':'Uscita · ')+(x.category||'Senza categoria');categoryTotals[k]=(categoryTotals[k]||0)+Number(x.amount||0);});
  const categories=Object.entries(categoryTotals).sort((a,b)=>b[1]-a[1]);
  const recentOrders=[...orders].sort((a,b)=>String(b.order_date).localeCompare(String(a.order_date))).slice(0,10);
  host.querySelector('#report-content').innerHTML='<div class="metrics">'+cards.map(x=>'<div class="card"><div class="metrichead">'+esc(x[0])+'</div><div class="value">'+esc(String(x[1]))+'</div><div class="carddesc">'+esc(x[2])+'</div></div>').join('')+'</div><div class="orvcard"><div class="orvhead"><div><h2>Andamento mensile</h2><p>Ordini vendita e movimenti finanziari registrati · ultimi sei mesi del periodo</p></div><div class="chartlegend"><span><i class="dot" style="background:#7894ff"></i>Ordini</span><span><i class="dot" style="background:#42d6a1"></i>Entrate</span><span><i class="dot" style="background:#eabf71"></i>Uscite</span></div></div><div class="chartwrap"><svg id="monthly-report-chart" viewBox="0 0 680 165" preserveAspectRatio="none"><g stroke="#243044"><path d="M8 18H670 M8 55H670 M8 92H670 M8 130H670"/></g>'+chartBars+'</svg></div></div><div class="module-grid" style="margin-top:14px"><div class="orvcard"><div class="orvhead"><div><h2>Ordini di vendita</h2><p>'+orders.length+' ordini nel periodo selezionato</p></div></div>'+(recentOrders.length?'<div class="orvwrap"><table class="orvtable"><thead><tr><th>Ordine</th><th>Cliente</th><th>Data</th><th>Stato</th><th>Totale</th></tr></thead><tbody>'+recentOrders.map(x=>'<tr><td>'+esc(x.order_number||'—')+'</td><td>'+esc(customers[x.customer_id]||'—')+'</td><td>'+esc(dateFmt(x.order_date))+'</td><td>'+esc(labels[x.status]||x.status||'—')+'</td><td>'+esc(money(x.total))+'</td></tr>').join('')+'</tbody></table></div>':'<div class="orvempty">Nessun ordine nel periodo.</div>')+'</div><div class="orvcard"><div class="orvhead"><div><h2>Movimenti per categoria</h2><p>Solo movimenti registrati, non bozze.</p></div></div>'+(categories.length?'<div class="orvwrap"><table class="orvtable"><thead><tr><th>Categoria</th><th>Importo</th></tr></thead><tbody>'+categories.map(x=>'<tr><td>'+esc(x[0])+'</td><td>'+esc(money(x[1]))+'</td></tr>').join('')+'</tbody></table></div>':'<div class="orvempty">'+(financeR.error?'Dati finanziari non disponibili per il ruolo corrente.':'Nessun movimento registrato nel periodo.')+'</div>')+'</div><div class="orvcard"><div class="orvhead"><div><h2>Acquisti</h2><p>'+purchases.length+' ordini di acquisto nel periodo · '+money(purchases.reduce((a,x)=>a+Number(x.total||0),0))+'</p></div></div><div class="hint">Valori derivati dagli ordini di acquisto registrati nel workspace.</div></div><div class="orvcard"><div class="orvhead"><div><h2>Scorte da controllare</h2><p>'+lowStock.length+' prodotti alla soglia minima o sotto soglia.</p></div></div>'+(lowStock.length?'<div class="orvwrap"><table class="orvtable"><thead><tr><th>SKU</th><th>Prodotto</th><th>Giacenza</th><th>Scorta minima</th></tr></thead><tbody>'+lowStock.slice(0,20).map(x=>'<tr><td>'+esc(x.sku||'—')+'</td><td>'+esc(x.name)+'</td><td>'+esc(String(x.stock_qty??0))+'</td><td>'+esc(String(x.stock_min??0))+'</td></tr>').join('')+'</tbody></table></div>':'<div class="orvempty">Nessun prodotto sotto scorta minima, oppure nessuna soglia configurata.</div>')+'</div></div>'+(errors.length?'<div class="orvempty" style="margin-top:12px">Alcune sezioni non sono disponibili per i permessi correnti o per un errore di lettura. I dati accessibili restano visibili.</div>':'');
  $('#report-export').onclick=()=>{
   const lines=[['Tipo','Data','Riferimento','Stato','Importo'],...orders.map(x=>['Ordine vendita',x.order_date,x.order_number,x.status,x.total]),...tx.map(x=>[x.kind==='income'?'Entrata':'Uscita',x.transaction_date,x.description,x.status,x.amount]),...purchases.map(x=>['Ordine acquisto',x.order_date,x.purchase_number,x.status,x.total])];
   const quote=v=>'"'+String(v??'').replace(/"/g,'""')+'"';
   const csv='\ufeff'+lines.map(line=>line.map(quote).join(';')).join('\r\n');
   const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));const link=document.createElement('a');link.href=url;link.download='orvex-report-'+from+'-'+to+'.csv';document.body.appendChild(link);link.click();link.remove();setTimeout(()=>URL.revokeObjectURL(url),1000);
  };
 };
 $('#report-refresh').onclick=load;
 await load();
}
async function renderLeaveRequests(host){
 const box=document.createElement('div');
 box.className='orvcard';
 box.innerHTML='<div class="orvhead"><div><h2>Ferie e permessi</h2><p>Richieste del personale con approvazione tracciata e accesso per workspace.</p></div><div class="orvhead-actions"><button class="btn primary" type="button" data-new-leave>＋ Nuova richiesta</button></div></div><div data-leave-grid><div class="orvempty">Caricamento richieste…</div></div>';
 host.appendChild(box);
 const grid=box.querySelector('[data-leave-grid]');
 box.querySelector('[data-new-leave]').onclick=()=>openLeaveRequestForm();
 const {data,error}=await db.from('employee_leave_requests')
  .select('id,employee_name,leave_type,start_date,end_date,reason,status,decision_note,created_at,requested_by')
  .eq('organization_id',org.id)
  .order('created_at',{ascending:false})
  .limit(200);
 if(error){grid.innerHTML='<div class="orvempty">Richieste non disponibili: '+esc(error.message)+'</div>';return;}
 const rows=data||[];
 if(!rows.length){grid.innerHTML='<div class="orvempty">Nessuna richiesta presente. I dipendenti collegati al proprio account possono inviare la prima richiesta.</div>';return;}
 const types={annual:'Ferie',sick:'Malattia',parental:'Congedo parentale',unpaid:'Permesso non retribuito',other:'Altro'};
 const reviewers=['owner','admin','manager','hr'].includes(role);
 grid.innerHTML='<div class="orvwrap"><table class="orvtable"><thead><tr><th>Dipendente</th><th>Tipo</th><th>Dal</th><th>Al</th><th>Stato</th><th>Note</th><th>Azioni</th></tr></thead><tbody>'+rows.map(r=>{
  const statusClass=r.status==='approved'?'good':r.status==='pending'?'warn':r.status==='rejected'?'bad':'';
  const actions=(reviewers&&r.status==='pending'?'<button type="button" data-leave-review="approved" data-id="'+esc(r.id)+'">Approva</button><button type="button" data-leave-review="rejected" data-id="'+esc(r.id)+'">Respingi</button>':'')+(r.requested_by===user.id&&r.status==='pending'?'<button type="button" data-leave-cancel="'+esc(r.id)+'">Annulla</button>':'');
  return '<tr><td><strong>'+esc(r.employee_name)+'</strong></td><td>'+esc(types[r.leave_type]||r.leave_type)+'</td><td>'+esc(dateFmt(r.start_date))+'</td><td>'+esc(dateFmt(r.end_date))+'</td><td><span class="status '+statusClass+'">'+esc(labels[r.status]||r.status)+'</span></td><td>'+esc(r.decision_note||r.reason||'—')+'</td><td>'+(actions||'—')+'</td></tr>';
 }).join('')+'</tbody></table></div><p class="toolbar-note" style="margin-top:10px">Mostrate fino a 200 richieste recenti. Le richieste dei dipendenti sono visibili solo al richiedente e ai responsabili autorizzati.</p>';
 grid.querySelectorAll('[data-leave-review]').forEach(btn=>btn.onclick=async()=>{
  const decision=btn.dataset.leaveReview;
  if(!confirm(decision==='approved'?'Confermare l’approvazione della richiesta?':'Confermare il rifiuto della richiesta?'))return;
  const note=prompt(decision==='approved'?'Nota di approvazione (facoltativa):':'Motivo del rifiuto (facoltativo):','');
  if(note===null)return;
  btn.disabled=true;
  const {error}=await db.rpc('review_employee_leave_request',{p_request_id:btn.dataset.id,p_decision:decision,p_note:note.trim()||null});
  if(error){toast(error.message);btn.disabled=false;return;}
  toast(decision==='approved'?'Richiesta approvata.':'Richiesta respinta.');
  await refresh(page);
 });
 grid.querySelectorAll('[data-leave-cancel]').forEach(btn=>btn.onclick=async()=>{
  if(!confirm('Annullare questa richiesta ancora in attesa?'))return;
  btn.disabled=true;
  const {error}=await db.rpc('cancel_employee_leave_request',{p_request_id:btn.dataset.leaveCancel});
  if(error){toast(error.message);btn.disabled=false;return;}
  toast('Richiesta annullata.');
  await refresh(page);
 });
}
function openLeaveRequestForm(){
 const back=document.createElement('div');
 back.className='modal-back';
 back.innerHTML='<div class="modal" role="dialog" aria-modal="true" aria-labelledby="leave-title"><h2 id="leave-title">Nuova richiesta ferie o permesso</h2><p class="hint">La richiesta sarà associata al profilo dipendente collegato al tuo account. Non inserire dettagli sanitari sensibili nel campo note.</p><form id="leave-form"><div class="form-grid"><div class="form-field"><label for="leave-type">Tipo richiesta</label><select id="leave-type" required><option value="annual">Ferie</option><option value="sick">Malattia</option><option value="parental">Congedo parentale</option><option value="unpaid">Permesso non retribuito</option><option value="other">Altro</option></select></div><div class="form-field"><label for="leave-start">Dal</label><input id="leave-start" type="date" required></div><div class="form-field"><label for="leave-end">Al</label><input id="leave-end" type="date" required></div><div class="form-field full"><label for="leave-reason">Nota per il responsabile (facoltativa)</label><textarea id="leave-reason" maxlength="1000" placeholder="Aggiungi una nota organizzativa, senza dati sanitari."></textarea></div></div><div class="error" id="leave-error" role="alert"></div><div class="modal-foot"><button class="btn" type="button" data-leave-close>Annulla</button><button class="btn primary" type="submit">Invia richiesta</button></div></form></div>';
 document.body.appendChild(back);
 back.querySelector('[data-leave-close]').onclick=()=>back.remove();
 back.addEventListener('click',e=>{if(e.target===back)back.remove();});
 back.querySelector('#leave-form').onsubmit=async e=>{
  e.preventDefault();
  const form=e.currentTarget,button=form.querySelector('button[type="submit"]');
  const start=form.querySelector('#leave-start').value,end=form.querySelector('#leave-end').value;
  const error=back.querySelector('#leave-error');
  if(!start||!end||end<start){error.textContent='Controlla l’intervallo delle date.';return;}
  button.disabled=true;button.textContent='Invio…';error.textContent='';
  const {error:rpcError}=await db.rpc('submit_employee_leave_request',{
   p_leave_type:form.querySelector('#leave-type').value,
   p_start_date:start,p_end_date:end,
   p_reason:form.querySelector('#leave-reason').value.trim()||null
  });
  if(rpcError){error.textContent=rpcError.message;button.disabled=false;button.textContent='Invia richiesta';return;}
  back.remove();toast('Richiesta inviata ai responsabili.');
  await refresh(page);
 };
}
async function refresh(id){
 if(id==='overview'){await renderOverview();return;}
 if(id==='reports'){await renderReports();return;}
 if(id==='platform'){renderPlatformConsole();return;}
 const def=modules[id];if(!def)return;
 const host=$('#'+id);host.innerHTML='<div class="module-intro"><div class="eyebrow">ORVEX WORKSPACE</div><h1 class="h1">'+esc(def.title)+'</h1><div class="sub">'+esc(def.desc)+'</div></div><div class="module-grid" id="grid-'+id+'"></div>';
 const grid=$('#grid-'+id);
 for(const item of def.items){const box=document.createElement('div');grid.appendChild(box);try{await renderConfig(item,box);}catch(e){box.innerHTML='<div class="orvcard"><h2>'+esc(item.title)+'</h2><div class="error">'+esc(e.message)+'</div></div>';}}
 if(['workflow','hr'].includes(id))await renderLeaveRequests(grid);
}
function renderPlatformConsole(){
 const host=$('#platform');
 host.innerHTML=`<div class="module-intro"><div class="eyebrow">ORVEX · CONTROLLO GLOBALE</div><h1 class="h1">Console piattaforma</h1><div class="sub">Area riservata al proprietario della piattaforma ORVEX, gestita come prodotto indipendente.</div></div><div class="orvcard"><div class="orvhead"><div><h2>Proprietà e identità</h2><p>Identità Platform Owner verificata dal database, non dal ruolo aziendale.</p></div><span class="status good">OWNER VERIFIED</span></div><div class="orvwrap"><table class="orvtable"><tbody><tr><th>Proprietario piattaforma</th><td>${esc(user?.email||'Account autenticato')}</td></tr><tr><th>Brand proprietario</th><td>ORVEX</td></tr><tr><th>Prodotto</th><td>ORVEX ERP</td></tr><tr><th>Workspace corrente</th><td>${esc(org?.name||'—')}</td></tr><tr><th>Ruolo workspace</th><td>${esc(labels[role]||role||'—')}</td></tr></tbody></table></div></div><div class="module-grid"><div class="orvcard"><div class="orvhead"><div><h2>Protezione tenant</h2><p>Le aziende lavorano in spazi separati.</p></div><span class="status good">ATTIVA</span></div><p class="sub">I dati e le operazioni aziendali restano isolati per workspace; le aziende non possono intervenire sul codice o sulle impostazioni globali.</p></div><div class="orvcard"><div class="orvhead"><div><h2>Governance piattaforma</h2><p>Controllo esclusivo del proprietario.</p></div><span class="status good">OWNER ONLY</span></div><p class="sub">Codice, architettura, sicurezza globale, versioni e rilasci sono riservati al Platform Owner. Le azioni amministrative verranno collegate a procedure backend protette prima di essere abilitate.</p></div><div class="orvcard"><div class="orvhead"><div><h2>Gestione evoluzioni</h2><p>Preparazione delle nuove funzionalità.</p></div><span class="status warn">CONTROLLED RELEASE</span></div><p class="sub">Le nuove funzioni saranno verificate prima della pubblicazione, per ridurre il rischio di interrompere il lavoro o modificare dati delle aziende.</p></div><div class="orvcard"><div class="orvhead"><div><h2>Funzioni globali</h2><p>Prossime aree della console.</p></div><span class="status">IN SVILUPPO</span></div><p class="sub">Catalogo moduli, stato release, impostazioni globali, diagnostica e audit piattaforma saranno aggiunti con controlli server-side dedicati.</p></div></div>`;
}
async function renderOverview(){
 const host=$('#overview-content');host.innerHTML='<div class="welcome"><div><div class="eyebrow">PANORAMICA AZIENDALE</div><h1 class="h1">Benvenuto in ORVEX</h1><div class="sub">Dati aggiornati del workspace '+esc(org.name)+'.</div></div><span class="status good">LIVE DATA</span></div><div class="metrics" id="metrics"></div><div class="row2"><div class="card chartcard"><div class="cardtitle">Andamento finanziario</div><div class="carddesc">Entrate e uscite registrate · ultimi 6 mesi</div><div class="chartwrap" id="chart"></div><div class="chartlegend"><span><i class="dot" style="background:#718cff"></i>Entrate</span><span><i class="dot" style="background:#42d6a1"></i>Uscite</span></div></div><div class="card"><div class="cardtitle">Stato operativo</div><div class="carddesc">Riepilogo dei principali processi</div><div id="ops" style="margin-top:18px"></div></div></div><div class="orvcard"><div class="orvhead"><div><h2>Attività recenti</h2><p>Ultimi ordini, clienti e movimenti registrati</p></div></div><div id="recent"></div></div>';
 const results=await Promise.all(['customers','deals','finance_transactions','products','projects','project_tasks','sales_orders','purchase_orders'].map(t=>safeRows(t)));
 const get=i=>results[i].rows||[], errs=results.filter(x=>x.error).map(x=>x.error);
 const cs=get(0),deals=get(1),tx=get(2),products=get(3),projects=get(4),tasks=get(5),orders=get(6),purchases=get(7);
 const financeUnavailable=!!results[2].error;
 const income=tx.filter(x=>x.kind==='income'&&x.status==='posted').reduce((a,x)=>a+Number(x.amount),0);
 const expense=tx.filter(x=>x.kind==='expense'&&x.status==='posted').reduce((a,x)=>a+Number(x.amount),0);
 const openDeals=deals.filter(x=>!['won','lost'].includes(x.stage)).reduce((a,x)=>a+Number(x.amount||0),0);
 const outstanding=orders.filter(x=>!['fulfilled','cancelled'].includes(x.status)).length;
 const cards=[
  ['Entrate registrate',financeUnavailable?'—':money(income),'Movimenti contabilizzati nel registro operativo','↗'],
  ['Uscite registrate',financeUnavailable?'—':money(expense),'Costi registrati nel workspace','↘'],
  ['Pipeline commerciale',money(openDeals),'Valore delle opportunità aperte','♧'],
  ['Clienti attivi',cs.filter(x=>x.status==='active').length,'Anagrafiche clienti attive','♙']
 ];
 $('#metrics').innerHTML=cards.map(x=>'<div class="card"><div class="metrichead">'+esc(x[0])+'<div class="metricicon">'+x[3]+'</div></div><div class="value">'+esc(x[1])+'</div><div class="trend"><span>'+esc(x[2])+'</span></div></div>').join('');
 const now=new Date(),months=[];for(let n=5;n>=0;n--){const d=new Date(now.getFullYear(),now.getMonth()-n,1);months.push({key:d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0'),label:d.toLocaleDateString('it-IT',{month:'short'}),income:0,expense:0});}
 tx.forEach(t=>{const m=months.find(x=>x.key===String(t.transaction_date||'').slice(0,7));if(m&&t.status==='posted')m[t.kind]+=Number(t.amount);});
 const max=Math.max(1,...months.flatMap(m=>[m.income,m.expense]));
 const bars=months.map((m,i)=>{const x=28+i*108,hi=Math.max(2,m.income/max*118),he=Math.max(2,m.expense/max*118);return '<rect x="'+x+'" y="'+(136-hi)+'" width="27" height="'+hi+'" rx="4" fill="#718cff"/><rect x="'+(x+32)+'" y="'+(136-he)+'" width="27" height="'+he+'" rx="4" fill="#42d6a1"/><text x="'+(x+29)+'" y="160" fill="#8290a7" font-size="10" text-anchor="middle">'+esc(m.label)+'</text>';}).join('');
 $('#chart').innerHTML='<svg viewBox="0 0 680 170" preserveAspectRatio="none"><g stroke="#243044"><path d="M10 18H670 M10 58H670 M10 98H670 M10 136H670"/></g>'+bars+'</svg>';
 const ops=[['Opportunità aperte',deals.filter(x=>!['won','lost'].includes(x.stage)).length],['Ordini vendita da evadere',outstanding],['Ordini acquisto',purchases.length],['Prodotti a catalogo',products.length],['Progetti attivi',projects.filter(x=>x.status==='active').length],['Attività non completate',tasks.filter(x=>x.status!=='done').length]];
 $('#ops').innerHTML=ops.map(x=>'<div style="display:flex;justify-content:space-between;padding:10px 0;border-bottom:1px solid #263449;font-size:12px;color:#aab8ca"><span>'+esc(x[0])+'</span><b style="color:#eaf0fa">'+x[1]+'</b></div>').join('');
 const recent=[...orders.map(x=>({date:x.created_at,title:'Ordine '+x.order_number,detail:money(x.total),kind:'Ordine vendita'})),...cs.map(x=>({date:x.created_at,title:'Cliente '+x.name,detail:x.company_name||x.email||'Anagrafica creata',kind:'CRM'})),...tx.map(x=>({date:x.created_at,title:x.description,detail:money(x.amount),kind:x.kind==='income'?'Entrata':'Uscita'}))].filter(x=>x.date).sort((a,b)=>new Date(b.date)-new Date(a.date)).slice(0,7);
 $('#recent').innerHTML=recent.length?'<div class="orvwrap"><table class="orvtable"><thead><tr><th>Attività</th><th>Modulo</th><th>Dettaglio</th><th>Data</th></tr></thead><tbody>'+recent.map(x=>'<tr><td><strong>'+esc(x.title)+'</strong></td><td>'+esc(x.kind)+'</td><td>'+esc(x.detail)+'</td><td>'+new Date(x.date).toLocaleDateString('it-IT')+'</td></tr>').join('')+'</tbody></table></div>':'<div class="orvempty">Il workspace è pronto. Inserisci il primo cliente, prodotto o movimento per iniziare.</div>';
 if(errs.length)host.insertAdjacentHTML('beforeend','<div class="orvempty" style="margin-top:14px">Alcuni indicatori non sono visibili con il tuo ruolo o non sono ancora disponibili. I permessi del database restano attivi.</div>');
}
async function init(){
 try{if(location.hash.includes('type=recovery'))showPasswordRecovery();else await boot();}catch(e){if($('#auth-error'))$('#auth-error').textContent=e.message;else toast(e.message||'Errore inizializzazione ORVEX.');}
}
init();
