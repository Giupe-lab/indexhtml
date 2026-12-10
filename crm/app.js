import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

const SUPABASE_URL = 'YOUR_SUPABASE_PROJECT_URL';
const SUPABASE_PUBLISHABLE_KEY = 'YOUR_SUPABASE_PUBLISHABLE_KEY';
const configured = !SUPABASE_URL.includes('YOUR_') && !SUPABASE_PUBLISHABLE_KEY.includes('YOUR_');
const supabase = configured ? createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
}) : null;

const $ = id => document.getElementById(id);
let user = null;
let workspace = null;
let authMode = 'signin';
let db = { contacts: [], tasks: [], activity: [] };
let booting = false;

const money = n => new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD', maximumFractionDigits: 0 }).format(Number(n) || 0);
const initials = s => String(s || '?').split(' ').map(x => x[0]).slice(0, 2).join('').toUpperCase();
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const isoToday = () => new Date().toISOString().slice(0, 10);
const displayTime = value => value ? new Intl.DateTimeFormat('en-US', { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit' }).format(new Date(value)) : 'Just now';

function toast(msg) {
  const t = $('toast');
  if (!t) return;
  t.textContent = msg;
  t.classList.add('show');
  window.setTimeout(() => t.classList.remove('show'), 2300);
}
function authMessage(msg, error = false) {
  const el = $('authMessage');
  if (!el) return;
  el.textContent = msg || '';
  el.classList.toggle('error', !!error);
}
function showAuth(message = '', error = false) {
  document.body.classList.remove('ready');
  $('authScreen').hidden = false;
  $('workspaceScreen').hidden = true;
  authMessage(message, error);
  $('authEmail').focus();
}
function showWorkspaceSetup() {
  document.body.classList.remove('ready');
  $('authScreen').hidden = true;
  $('workspaceScreen').hidden = false;
  $('workspaceEmail').textContent = user?.email || '';
  $('workspaceName').focus();
}
function setAuthMode(mode) {
  authMode = mode;
  $('authConfirmWrap').hidden = mode !== 'update';
  $('authSubmit').textContent = mode === 'signup' ? 'Create account' : mode === 'update' ? 'Update password' : 'Sign in';
  $('authToggle').hidden = mode === 'update';
  $('authReset').hidden = mode !== 'signin';
  $('authToggle').textContent = mode === 'signup' ? 'Already have an account? Sign in' : 'New to KLYRO? Create an account';
  $('authPassword').autocomplete = mode === 'signup' ? 'new-password' : 'current-password';
  $('authPassword').placeholder = mode === 'update' ? 'New password (at least 8 characters)' : 'Password';
  authMessage('');
}
function showApp() {
  $('authScreen').hidden = true;
  $('workspaceScreen').hidden = true;
  document.body.classList.add('ready');
  $('workspaceLabel').textContent = workspace?.name || 'Workspace';
  $('userBadge').textContent = initials(user?.email || 'K');
  $('accountEmail').textContent = user?.email || '—';
  $('workspaceInfo').textContent = workspace?.name || '—';
}

async function authSubmit(event) {
  event.preventDefault();
  if (!configured) return;
  const email = $('authEmail').value.trim();
  const password = $('authPassword').value;
  const confirm = $('authConfirm').value;
  $('authSubmit').disabled = true;
  try {
    if (authMode === 'signup') {
      if (password.length < 8) throw new Error('Use a password with at least 8 characters.');
      const { data, error } = await supabase.auth.signUp({
        email,
        password,
        options: { emailRedirectTo: window.location.href.split('#')[0].split('?')[0] }
      });
      if (error) throw error;
      if (data.session) await handleSession(data.session);
      else authMessage('Account created. Check your email, confirm the address, then sign in.');
    } else if (authMode === 'update') {
      if (password.length < 8) throw new Error('Use a password with at least 8 characters.');
      if (password !== confirm) throw new Error('The passwords do not match.');
      const { error } = await supabase.auth.updateUser({ password });
      if (error) throw error;
      setAuthMode('signin');
      authMessage('Password updated. Sign in with your new password.');
    } else {
      const { data, error } = await supabase.auth.signInWithPassword({ email, password });
      if (error) throw error;
      await handleSession(data.session);
    }
  } catch (error) {
    authMessage(error.message || 'Authentication failed.', true);
  } finally {
    $('authSubmit').disabled = false;
  }
}
async function requestPasswordReset() {
  if (!configured) return;
  const email = $('authEmail').value.trim();
  if (!email) return authMessage('Enter your email address first.', true);
  const { error } = await supabase.auth.resetPasswordForEmail(email, {
    redirectTo: window.location.href.split('#')[0].split('?')[0]
  });
  authMessage(error ? error.message : 'If the address is registered, a password reset email has been sent.', !!error);
}
async function signOut() {
  if (!supabase) return;
  const { error } = await supabase.auth.signOut();
  if (error) toast(error.message);
}

async function handleSession(session) {
  if (booting) return;
  if (!session?.user) {
    user = null;
    workspace = null;
    showAuth();
    return;
  }
  booting = true;
  try {
    user = session.user;
    const { data: memberships, error: memberError } = await supabase
      .from('klyro_memberships')
      .select('workspace_id, role')
      .eq('user_id', user.id);
    if (memberError) throw memberError;
    if (!memberships?.length) {
      showWorkspaceSetup();
      return;
    }
    const ids = memberships.map(m => m.workspace_id);
    const { data: workspaces, error: workspaceError } = await supabase
      .from('klyro_workspaces')
      .select('id, name')
      .in('id', ids)
      .order('created_at', { ascending: true });
    if (workspaceError) throw workspaceError;
    if (!workspaces?.length) {
      showWorkspaceSetup();
      return;
    }
    workspace = workspaces[0];
    await loadWorkspace();
    showApp();
  } catch (error) {
    showAuth(error.message || 'Could not load your workspace.', true);
  } finally {
    booting = false;
  }
}
async function createWorkspace(event) {
  event.preventDefault();
  const name = $('workspaceName').value.trim();
  if (name.length < 2) return toast('Workspace name must contain at least 2 characters.');
  $('createWorkspaceBtn').disabled = true;
  try {
    const { data, error } = await supabase.rpc('klyro_create_workspace', { p_name: name });
    if (error) throw error;
    const { data: ws, error: wsError } = await supabase
      .from('klyro_workspaces')
      .select('id, name')
      .eq('id', data)
      .single();
    if (wsError) throw wsError;
    workspace = ws;
    await loadWorkspace();
    showApp();
  } catch (error) {
    toast(error.message || 'Could not create workspace.');
  } finally {
    $('createWorkspaceBtn').disabled = false;
  }
}

async function loadWorkspace() {
  if (!workspace) return;
  const [contactsResult, tasksResult, activityResult] = await Promise.all([
    supabase.from('klyro_contacts').select('*').eq('workspace_id', workspace.id).order('updated_at', { ascending: false }),
    supabase.from('klyro_tasks').select('*').eq('workspace_id', workspace.id).order('due_date', { ascending: true }),
    supabase.from('klyro_activities').select('*').eq('workspace_id', workspace.id).order('created_at', { ascending: false }).limit(12)
  ]);
  if (contactsResult.error) throw contactsResult.error;
  if (tasksResult.error) throw tasksResult.error;
  if (activityResult.error) throw activityResult.error;
  db.contacts = (contactsResult.data || []).map(c => ({
    ...c, value: Number(c.deal_value || 0), updated: c.updated_at?.slice(0, 10) || ''
  }));
  db.tasks = (tasksResult.data || []).map(t => ({
    ...t, contactId: t.contact_id || '', due: t.due_date || ''
  }));
  db.activity = (activityResult.data || []).map(a => ({
    ...a, time: displayTime(a.created_at)
  }));
  render();
}
async function recordActivity(title, detail, icon = '•', contactId = null) {
  const { error } = await supabase.from('klyro_activities').insert({
    workspace_id: workspace.id,
    contact_id: contactId || null,
    title,
    detail,
    icon,
    created_by: user.id
  });
  if (error) console.warn('Activity log:', error.message);
}

function contactName(id) {
  return db.contacts.find(c => c.id === id)?.name || 'No contact';
}
function contactRow(c, actions = false) {
  return '<tr><td><div class="person"><div class="person-avatar">' + initials(c.name) + '</div><div><b>' + esc(c.name) + '</b><small>' + esc(c.email || 'No email') + '</small></div></div></td><td>' + esc(c.company || '—') + '</td>' + (actions ? '<td>' + esc(c.phone || '—') + '</td>' : '') + '<td><span class="pill ' + c.status + '">' + c.status + '</span></td><td>' + money(c.value) + '</td>' + (actions ? '<td><div class="row-actions"><button class="icon-btn" data-edit="' + c.id + '" title="Edit">✎</button><button class="icon-btn" data-delete="' + c.id + '" title="Delete">×</button></div></td>' : '<td>' + esc(c.updated || '—') + '</td>') + '</tr>';
}
function render() {
  const open = db.contacts.filter(c => !['Won', 'Lost'].includes(c.status));
  $('statContacts').textContent = db.contacts.length;
  $('statOpen').textContent = open.length;
  $('statValue').textContent = money(open.reduce((a, c) => a + Number(c.value || 0), 0));
  $('statTasks').textContent = db.tasks.filter(t => !t.done).length;
  const stages = ['Lead', 'Qualified', 'Proposal', 'Won'];
  $('pipelineSummary').innerHTML = stages.map(s => {
    const rows = db.contacts.filter(c => c.status === s);
    const value = rows.reduce((a, c) => a + Number(c.value || 0), 0);
    return '<div class="stage"><small>' + s + '</small><strong>' + rows.length + '</strong><span>' + money(value) + '</span><div class="stage-bar"><i style="width:' + Math.min(100, db.contacts.length ? rows.length / db.contacts.length * 100 : 0) + '%"></i></div></div>';
  }).join('');
  $('activityList').innerHTML = db.activity.slice(0, 4).map(a => '<div class="activity-item"><div class="activity-dot">' + esc(a.icon) + '</div><div><b>' + esc(a.title) + '</b><p>' + esc(a.detail) + '</p><time>' + esc(a.time) + '</time></div></div>').join('') || '<div class="empty">No activity yet.</div>';
  $('recentRows').innerHTML = db.contacts.slice().sort((a, b) => (b.updated || '').localeCompare(a.updated || '')).slice(0, 5).map(c => contactRow(c)).join('') || '<tr><td colspan="5" class="empty">No contacts yet.</td></tr>';
  renderContacts();
  renderPipeline();
  renderTasks();
}
function renderContacts() {
  const q = $('contactSearch').value.toLowerCase(), f = $('statusFilter').value;
  const rows = db.contacts.filter(c => (!f || c.status === f) && [c.name, c.company, c.email, c.phone].join(' ').toLowerCase().includes(q));
  $('contactRows').innerHTML = rows.map(c => contactRow(c, true)).join('') || '<tr><td colspan="6" class="empty">No contacts match your search.</td></tr>';
}
function renderPipeline() {
  const stages = ['Lead', 'Qualified', 'Proposal', 'Won', 'Lost'];
  $('pipelineStats').innerHTML = stages.map(s => {
    const rows = db.contacts.filter(c => c.status === s);
    return '<div class="card stat"><div class="stat-head">' + s + '</div><strong>' + rows.length + '</strong><span class="muted" style="font-size:10px">' + money(rows.reduce((n, c) => n + Number(c.value || 0), 0)) + ' value</span></div>';
  }).join('');
  $('dealRows').innerHTML = db.contacts.filter(c => Number(c.value) > 0).map(c => '<tr><td><b>' + esc(c.name) + '</b></td><td>' + esc(c.company || '—') + '</td><td><span class="pill ' + c.status + '">' + c.status + '</span></td><td>' + money(c.value) + '</td><td>' + esc(c.email || '—') + '</td><td><button class="icon-btn" data-edit="' + c.id + '">Edit</button></td></tr>').join('') || '<tr><td colspan="6" class="empty">Add a contact to start your pipeline.</td></tr>';
}
function renderTasks() {
  const sorted = db.tasks.slice().sort((a, b) => a.done - b.done || (a.due || '').localeCompare(b.due || ''));
  $('taskCount').textContent = db.tasks.filter(t => !t.done).length + ' pending';
  $('taskList').innerHTML = sorted.map(t => '<div class="task ' + (t.done ? 'done' : '') + '"><input type="checkbox" data-task="' + t.id + '" ' + (t.done ? 'checked' : '') + '><div><b>' + esc(t.title) + '</b><small>' + esc(contactName(t.contactId)) + '</small></div><span class="task-date">' + esc(t.due || 'No due date') + '</span><button class="icon-btn" data-task-delete="' + t.id + '">×</button></div>').join('') || '<div class="empty">No tasks yet. Add a follow-up to get started.</div>';
}
function go(page) {
  document.querySelectorAll('.section').forEach(x => x.classList.remove('active'));
  $('page-' + page).classList.add('active');
  document.querySelectorAll('.nav button').forEach(x => x.classList.toggle('active', x.dataset.page === page));
  $('crumb').textContent = ({ overview: 'Overview', contacts: 'Contacts', pipeline: 'Sales pipeline', tasks: 'Tasks & follow-ups', settings: 'Settings & data' })[page];
  $('sidebar').classList.remove('open');
}
function openContact(c) {
  $('contactForm').reset();
  $('contactId').value = c?.id || '';
  $('modalTitle').textContent = c ? 'Edit contact' : 'Add contact';
  $('name').value = c?.name || '';
  $('company').value = c?.company || '';
  $('email').value = c?.email || '';
  $('phone').value = c?.phone || '';
  $('status').value = c?.status || 'Lead';
  $('value').value = c?.value ?? 0;
  $('notes').value = c?.notes || '';
  $('contactModal').classList.add('open');
}
function closeContact() { $('contactModal').classList.remove('open'); }
function exportCsv() {
  const cols = ['name', 'company', 'email', 'phone', 'status', 'value', 'notes', 'updated'];
  const lines = [cols.join(','), ...db.contacts.map(c => cols.map(k => '"' + String(c[k] ?? '').replace(/"/g, '""') + '"').join(','))];
  const blob = new Blob(['\ufeff' + lines.join('\r\n')], { type: 'text/csv;charset=utf-8' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'klyro-crm-contacts.csv';
  a.click();
  URL.revokeObjectURL(a.href);
  toast('Contacts exported');
}
async function saveContact(event) {
  event.preventDefault();
  if (!workspace || !user) return;
  const id = $('contactId').value;
  const payload = {
    workspace_id: workspace.id,
    name: $('name').value.trim(),
    company: $('company').value.trim(),
    email: $('email').value.trim(),
    phone: $('phone').value.trim(),
    status: $('status').value,
    deal_value: Number($('value').value) || 0,
    notes: $('notes').value.trim(),
    updated_at: new Date().toISOString(),
    created_by: user.id
  };
  try {
    if (id) {
      const { error } = await supabase.from('klyro_contacts').update(payload).eq('id', id).eq('workspace_id', workspace.id);
      if (error) throw error;
      await recordActivity('Contact updated', payload.name + ' details were updated.', '✎', id);
    } else {
      const { data, error } = await supabase.from('klyro_contacts').insert(payload).select('id').single();
      if (error) throw error;
      await recordActivity('New contact added', payload.name + ' was added to your contacts.', '＋', data.id);
    }
    await loadWorkspace();
    closeContact();
    toast(id ? 'Contact updated' : 'Contact added');
  } catch (error) {
    toast(error.message || 'Could not save contact.');
  }
}
async function deleteContact(id) {
  const c = db.contacts.find(x => x.id === id);
  if (!c || !confirm('Delete ' + c.name + '?')) return;
  const { error } = await supabase.from('klyro_contacts').delete().eq('id', id).eq('workspace_id', workspace.id);
  if (error) return toast(error.message);
  await recordActivity('Contact deleted', c.name + ' was removed.', '×');
  await loadWorkspace();
  toast('Contact deleted');
}
async function addTask(event) {
  event.preventDefault();
  const title = $('taskTitle').value.trim();
  const payload = {
    workspace_id: workspace.id,
    title,
    due_date: $('taskDue').value || null,
    contact_id: $('taskContact').value || null,
    done: false,
    created_by: user.id
  };
  const { error } = await supabase.from('klyro_tasks').insert(payload);
  if (error) return toast(error.message);
  await recordActivity('Follow-up task created', title, '✓', payload.contact_id);
  await loadWorkspace();
  $('taskModal').classList.remove('open');
  toast('Task added');
}
async function updateTask(id, done) {
  const { error } = await supabase.from('klyro_tasks').update({ done, updated_at: new Date().toISOString() }).eq('id', id).eq('workspace_id', workspace.id);
  if (error) toast(error.message);
  else await loadWorkspace();
}
async function deleteTask(id) {
  const { error } = await supabase.from('klyro_tasks').delete().eq('id', id).eq('workspace_id', workspace.id);
  if (error) toast(error.message);
  else { await loadWorkspace(); toast('Task deleted'); }
}
function exportBackup() {
  const blob = new Blob([JSON.stringify({ workspace: workspace?.name, exported_at: new Date().toISOString(), contacts: db.contacts, tasks: db.tasks, activity: db.activity }, null, 2)], { type: 'application/json' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'klyro-crm-cloud-backup.json';
  a.click();
  URL.revokeObjectURL(a.href);
  toast('Backup downloaded');
}

document.querySelectorAll('[data-page]').forEach(b => b.addEventListener('click', () => go(b.dataset.page)));
document.querySelectorAll('[data-goto]').forEach(b => b.addEventListener('click', () => go(b.dataset.goto)));
document.querySelectorAll('[data-add]').forEach(b => b.addEventListener('click', () => openContact()));
$('mobileMenu').onclick = () => $('sidebar').classList.toggle('open');
$('closeModal').onclick = $('cancelModal').onclick = closeContact;
$('contactModal').addEventListener('click', e => { if (e.target === $('contactModal')) closeContact(); });
$('contactForm').addEventListener('submit', saveContact);
document.addEventListener('click', async e => {
  const edit = e.target.closest('[data-edit]');
  if (edit) { const c = db.contacts.find(x => x.id === edit.dataset.edit); if (c) openContact(c); }
  const del = e.target.closest('[data-delete]');
  if (del) await deleteContact(del.dataset.delete);
  const td = e.target.closest('[data-task-delete]');
  if (td) await deleteTask(td.dataset.taskDelete);
});
$('contactSearch').addEventListener('input', renderContacts);
$('statusFilter').addEventListener('change', renderContacts);
$('exportTop').onclick = $('exportContacts').onclick = $('exportSettings').onclick = exportCsv;
$('backupJson').onclick = exportBackup;
$('addTask').onclick = () => {
  $('taskForm').reset();
  $('taskContact').innerHTML = '<option value="">No contact</option>' + db.contacts.map(c => '<option value="' + c.id + '">' + esc(c.name) + '</option>').join('');
  $('taskDue').value = isoToday();
  $('taskModal').classList.add('open');
};
$('closeTask').onclick = $('cancelTask').onclick = () => $('taskModal').classList.remove('open');
$('taskForm').addEventListener('submit', addTask);
$('taskList').addEventListener('change', e => {
  if (e.target.matches('[data-task]')) updateTask(e.target.dataset.task, e.target.checked);
});
$('authForm').addEventListener('submit', authSubmit);
$('authToggle').onclick = () => setAuthMode(authMode === 'signup' ? 'signin' : 'signup');
$('authReset').onclick = requestPasswordReset;
$('workspaceForm').addEventListener('submit', createWorkspace);
$('signOut').onclick = $('signOutSettings').onclick = signOut;

$('today').textContent = new Intl.DateTimeFormat('en-US', { weekday: 'short', month: 'short', day: 'numeric' }).format(new Date());

async function start() {
  if (!configured) {
    $('authSetupWarning').hidden = false;
    $('authSubmit').disabled = true;
    $('authToggle').disabled = true;
    $('authReset').disabled = true;
    showAuth('Set your Supabase project URL and publishable key in index.html, then reload this page.');
    return;
  }
  $('authSetupWarning').hidden = true;
  supabase.auth.onAuthStateChange((event, session) => {
    if (event === 'PASSWORD_RECOVERY') {
      setAuthMode('update');
      showAuth('Enter and confirm your new password.');
      return;
    }
    if (event === 'SIGNED_OUT') {
      user = null;
      workspace = null;
      showAuth('You have signed out.');
      return;
    }
    if (session?.user && !booting) window.setTimeout(() => handleSession(session), 0);
  });
  const { data, error } = await supabase.auth.getSession();
  if (error) return showAuth(error.message, true);
  if (data.session) await handleSession(data.session);
  else { showAuth(); setAuthMode('signin'); }
}
start().catch(error => showAuth(error.message || 'KLYRO could not start.'));
