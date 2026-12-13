import { firebaseConfig } from './config-v20.js';
import { changesBetween, equals, features, managed, mergeDraft, validate, restrictedChanges, countdown } from './state-v20.js';

const $ = id => document.getElementById(id);
const inputs = [...document.querySelectorAll('[data-field]')];
const fallback = 'This feature is temporarily unavailable. Please try again later.';
const names = new Map(features.map(([key, name]) => [key, name]));
const templates = {
  maintenance: name => `${name} is temporarily paused for maintenance. Please try again later.`,
  review: name => `We are checking the accuracy of ${name}. It will be available again once the review is complete.`,
  soon: name => `${name} is temporarily unavailable. Please check back for updates.`,
};

let backend, actor, activeRole = false, roleName = null, ready = false, busy = false;
let selected = features[0][0];
let live = managed(), draft = managed(), baseline = managed(), revision = 0, draftRevision = 0;
let history = [], stopRole, stopConfig, stopHistory, sessionTimer;

function element(tag, content, className) {
  const node = document.createElement(tag);
  if (content != null) node.textContent = content;
  if (className) node.className = className;
  return node;
}

function report(message, error = false) {
  $('status').textContent = message;
  $('status').classList.toggle('error', error);
}

function isStale() {
  return draftRevision !== revision || !equals(baseline, live);
}

function changeRow(change) {
  const row = element('li');
  row.append(element('strong', change.label));
  const values = element('div', null, 'change-values');
  for (const [label, value, style] of [
    ['Before', change.before, 'change-before'],
    ['After', change.after, 'change-after'],
  ]) {
    const cell = element('div', null, style);
    cell.append(element('small', label), element('span', value));
    values.append(cell);
  }
  row.append(values);
  return row;
}

function localDateInput(ms) {
  const date = new Date(ms);
  return new Date(ms - date.getTimezoneOffset() * 60000).toISOString().slice(0, 19);
}

function actionState() {
  const stale = isStale();
  const changes = changesBetween(live, draft);
  const paused = features.filter(([key]) => draft.disabled_features[key]).length;
  $('available-count').textContent = features.length - paused;
  $('paused-count').textContent = paused;
  $('change-count').textContent = changesBetween(baseline, draft).length;
  $('live-access').textContent = !ready ? 'Unknown' : live.maintenance_mode ? 'Maintenance' :
    live.force_update ? `Update ≥ ${live.min_supported_version}` : 'Open';
  $('maintenance-panel').classList.toggle('danger-active', draft.maintenance_mode || live.maintenance_mode);
  $('update-panel').classList.toggle('danger-active', draft.force_update || live.force_update);
  $('maintenance-live').textContent = live.maintenance_mode ? (live.maintenance_until > Date.now() ? 'LIVE — maintenance active' : 'Deadline reached — waiting for server reopening') : 'LIVE — maintenance off';
  $('maintenance-end').required = draft.maintenance_mode;
  for (const el of document.querySelectorAll('#desk input, #desk textarea, #desk select, #desk button')) el.disabled = busy;
  $('reopen-controls').hidden = !draft.maintenance_mode && !draft.force_update;
  $('banner-preview').hidden = !draft.banner_enabled || !draft.banner_message.trim();
  $('banner-preview').textContent = draft.banner_message;
  $('publish').disabled = busy || !ready || changes.length === 0 || stale;
  $('publish-help').textContent = busy ? 'Publishing…' : !ready ? 'Publishing blocked: waiting for server confirmation of app_config/current.' : stale ? 'Publishing blocked: sync your draft first.' : changes.length === 0 ? 'Publishing blocked: make a change first.' : 'Ready to review and publish.';
  $('preview-notice').disabled = busy || draft.disabled_features[selected] !== true;
  $('reset').disabled = busy;
  $('connection').textContent = ready ? `Live Firestore · Revision ${revision}` : 'Waiting for a confirmed Firestore connection';
  $('sync').hidden = !stale;
  if (stale) {
    const { conflicts } = mergeDraft(baseline, draft, live);
    $('sync-message').textContent = conflicts.length
      ? 'These fields changed both in your draft and in the live settings.'
      : 'Your edits can be combined with the live changes without overwriting them.';
    $('sync-list').replaceChildren(...conflicts.map(changeRow));
    $('sync-draft').textContent = conflicts.length ? 'Sync and keep my conflicting edits' : 'Sync draft';
  }
}

function draftChanged() {
  report(isStale() ? 'Sync the draft before publishing.' :
    equals(live, draft) ? 'Draft matches the live settings.' : 'Unsaved draft · Users still see the live settings.');
  actionState();
}

function renderFeatures() {
  const query = $('feature-search').value.trim().toLowerCase();
  const filter = $('feature-filter').value;
  const visible = features.filter(([id, name, description]) => {
    const paused = draft.disabled_features[id] === true;
    return (filter === 'all' || paused === (filter === 'paused')) &&
      `${name} ${description}`.toLowerCase().includes(query);
  });
  const grid = $('feature-grid');
  grid.replaceChildren(...visible.map(([id, name, description]) => {
    const paused = draft.disabled_features[id] === true;
    const card = element('div', null, 'feature panel');
    card.dataset.feature = id;
    card.classList.toggle('chosen', selected === id);
    const select = element('button', null, 'feature-name');
    select.type = 'button';
    select.append(element('strong', name), element('small', description));
    select.setAttribute('aria-pressed', String(selected === id));
    select.addEventListener('click', () => { selected = id; renderFeatures(); renderSelected(); $('notice').focus(); });
    const toggle = element('button', paused ? 'Paused' : 'Available', paused ? 'pill paused' : 'pill available');
    toggle.type = 'button';
    toggle.setAttribute('aria-label', `${name}: ${paused ? 'paused' : 'available'}`);
    toggle.setAttribute('role', 'switch');
    toggle.setAttribute('aria-checked', String(!paused));
    toggle.addEventListener('click', () => {
      if (busy) return;
      if (!paused && roleName !== 'owner') { report('Only the owner can pause a feature.', true); return; }
      draft.disabled_features[id] = !paused;
      selected = id;
      renderFeatures();
      renderSelected();
      draftChanged();
      const replacement = grid.querySelector(`[data-feature="${id}"] [role="switch"]`);
      (replacement ?? $('feature-filter')).focus();
    });
    card.append(select, toggle);
    return card;
  }));
  if (!visible.length) grid.append(element('p', 'No features match this filter.', 'hint'));
}

function renderSelected() {
  const [, name, description] = features.find(([key]) => key === selected);
  const paused = draft.disabled_features[selected] === true;
  $('selected-name').textContent = name;
  $('notice').value = draft.feature_notices[selected] ?? '';
  $('notice-length').textContent = `${$('notice').value.length}/500`;
  $('notice-template').value = '';
  $('preview').classList.toggle('off', paused);
  $('preview-icon').textContent = paused ? '×' : '↗';
  $('preview-title').textContent = name;
  $('preview-caption').textContent = paused ? 'Temporarily unavailable · Tap for details' : description;
  $('preview-notice').disabled = !paused;
}

function renderHistory() {
  const rows = history.map(event => {
    const row = element('li', null, 'history-entry');
    const info = element('div');
    info.append(
      element('strong', `Revision ${event.revision} · ${event.reason}`),
      element('small', event.date ? new Intl.DateTimeFormat(undefined, { dateStyle: 'medium', timeStyle: 'short' }).format(event.date) : 'Awaiting server time'),
    );
    const changes = changesBetween(managed(event.before), managed(event.after));
    const detail = element('details', null, 'history-detail');
    detail.append(element('summary', `View ${changes.length} ${changes.length === 1 ? 'change' : 'changes'}`));
    const values = element('ul', null, 'changes');
    values.append(...changes.map(changeRow));
    detail.append(values);
    info.append(detail);
    row.append(info);
    return row;
  });
  $('history-list').replaceChildren(...(rows.length ? rows : [element('li', 'Published changes will appear here.', 'hint')]));
}

function render() {
  for (const input of inputs) {
    const value = draft[input.dataset.field];
    if (input.type === 'checkbox') input.checked = value;
    else input.value = value;
  }
  $('maintenance-end').value = draft.maintenance_until ? localDateInput(draft.maintenance_until) : '';
  renderFeatures();
  renderSelected();
  renderHistory();
  actionState();
}

function replaceFromLive() {
  draft = managed(live);
  baseline = managed(live);
  draftRevision = revision;
  render();
}

function showDesk(show) {
  $('desk').hidden = !show;
  $('gate').hidden = show;
  if (show) render();
}

function stopLiveData() {
  stopConfig?.(); stopHistory?.();
  stopConfig = stopHistory = undefined;
  activeRole = false;
  roleName = null;
  ready = false;
  history = [];
  live = managed();
  revision = 0;
  replaceFromLive();
}

function listenToAdmin(user) {
  clearTimeout(sessionTimer);
  actor = user;
  stopRole?.();
  stopLiveData();
  $('exit').hidden = !user;
  $('exit').textContent = 'Sign out';
  $('environment').textContent = user ? 'Checking access' : 'Private';
  $('gate-error').textContent = '';
  $('password').value = '';
  $('master-key').value = '';
  if ($('review').open) $('review').close();
  showDesk(false);
  if (!user) { $('gate-copy').textContent = 'Sign in with your administrator email and password.'; return; }
  const signedInAt = Date.parse(user.metadata?.lastSignInTime ?? '') || Date.now();
  const remaining = signedInAt + 3600000 - Date.now();
  if (remaining <= 0) { backend.logout(); return; }
  sessionTimer = setTimeout(() => backend.logout(), remaining);
  $('gate-copy').textContent = 'Checking your administrator access…';
  stopRole = backend.watchRole(user.uid, role => {
    if (actor?.uid !== user.uid) return;
    roleName = role;
    if (!['owner', 'admin'].includes(role)) {
      stopLiveData();
      showDesk(false);
      $('environment').textContent = 'Access restricted';
      if ($('review').open) $('review').close();
      $('gate-copy').textContent = 'This account has no administrator access.';
      $('gate-error').textContent = `Ask the project owner to approve your Firebase UID: ${user.uid}`;
      return;
    }
    if (activeRole) { $('environment').textContent = role === 'owner' ? 'Owner · protected controls' : 'Administrator'; actionState(); return; }
    activeRole = true;
    $('environment').textContent = role === 'owner' ? 'Owner · protected controls' : 'Administrator';
    showDesk(true);
    const sessionUid = user.uid;
    stopConfig = backend.watchConfig((data, confirmed) => {
      if (actor?.uid !== sessionUid || !activeRole) return;
      const wasClean = equals(baseline, draft);
      live = managed(data);
      revision = data?.admin_revision ?? 0;
      ready = Boolean(data) && confirmed;
      if (wasClean || equals(live, draft)) replaceFromLive();
      if (!data) report('Create app_config/current in Firebase before publishing.', true);
      else draftChanged();
      actionState();
    }, error => { ready = false; actionState(); report(error.message, true); });
    stopHistory = backend.watchHistory(events => { history = events; renderHistory(); $('history-status').textContent = 'Audit history connected.'; }, error => { $('history-status').textContent = 'Audit history unavailable: ' + error.message + ' — check admin_config_history permissions.'; });
  }, error => {
    stopLiveData();
    showDesk(false);
    $('gate-error').textContent = error.message;
  });
}

for (const input of inputs) {
  input.addEventListener('input', () => {
    draft[input.dataset.field] = input.type === 'checkbox' ? input.checked : input.value;
    draftChanged();
  });
}
$('notice').addEventListener('input', e => {
  draft.feature_notices[selected] = e.target.value;
  $('notice-length').textContent = `${e.target.value.length}/500`;
  draftChanged();
});
$('feature-search').addEventListener('input', renderFeatures);
$('feature-filter').addEventListener('change', renderFeatures);
$('notice-template').addEventListener('change', event => {
  const template = templates[event.target.value];
  if (!template) return;
  if ((draft.feature_notices[selected] ?? '').trim() &&
      !window.confirm('Replace the existing notice with this template?')) {
    event.target.value = '';
    return;
  }
  draft.feature_notices[selected] = template(names.get(selected));
  renderSelected();
  draftChanged();
});
$('reopen').addEventListener('click', () => {
  draft.maintenance_mode = false;
  draft.force_update = false;
  draft.maintenance_until = 0;
  render();
  draftChanged();
  report('Reopening is staged. Review and publish to apply it.');
});
$('sync-draft').addEventListener('click', () => {
  draft = mergeDraft(baseline, draft, live, true).merged;
  baseline = managed(live);
  draftRevision = revision;
  render();
  report('Draft synced with the live settings. Review it before publishing.');
});
$('preview-notice').addEventListener('click', () => {
  $('dialog-title').textContent = names.get(selected);
  $('dialog-notice').textContent = draft.feature_notices[selected]?.trim() || fallback;
  $('notice-dialog').showModal();
});
for (const tab of document.querySelectorAll('[data-tab]')) {
  tab.addEventListener('click', () => {
    for (const btn of document.querySelectorAll('[data-tab]')) {
      const active = btn === tab;
      btn.setAttribute('aria-pressed', String(active));
      $(btn.dataset.tab).hidden = !active;
    }
  });
}
$('reset').addEventListener('click', () => {
  if (!equals(live, draft) && !window.confirm('Discard this draft and reload the live settings?')) return;
  replaceFromLive();
  draftChanged();
});
$('exit').addEventListener('click', async () => {
  try { await backend.logout(); } catch { report('Sign out failed. Close this tab to end the local session.', true); }
});
$('login-form').addEventListener('submit', async event => {
  event.preventDefault();
  if (!backend || $('login').disabled) return;
  $('login').disabled = true;
  $('gate-error').textContent = '';
  try { await backend.login($('email').value.trim(), $('password').value); }
  catch { $('gate-error').textContent = 'Sign-in failed. Check your credentials and account access, or wait before retrying.'; }
  finally { $('password').value = ''; $('login').disabled = false; }
});

function requiresConfirmation() {
  return restrictedChanges(live, draft).length > 0;
}

$('publish').addEventListener('click', () => {
  try {
    validate(draft, live);
    if (draft.maintenance_mode && (draft.maintenance_until <= Date.now() || draft.maintenance_until > Date.now() + 86400000)) throw new Error('Set a maintenance end within the next 24 hours.');
    if (requiresConfirmation() && roleName !== 'owner') throw new Error('Only the owner can enable blocking controls.');
    $('review-list').replaceChildren(...changesBetween(live, draft).map(changeRow));
    $('publish-reason').value = '';
    const confirm = requiresConfirmation();
    $('confirmation').hidden = !confirm;
    $('confirm-text').required = confirm;
    $('confirm-text').value = '';
    $('master-key').value = '';
    $('master-key').required = confirm;
    $('review-warning').hidden = !confirm;
    $('review-warning').textContent = '⚠ LIVE IMPACT: ' + restrictedChanges(live, draft).join(', ') + '. This can prevent users from accessing the app. Owner master-key approval is required.';
    $('review-error').textContent = '';
    $('review').showModal();
  } catch (error) { report(error.message, true); }
});
$('cancel').addEventListener('click', () => $('review').close());
$('review').addEventListener('close', () => { $('master-key').value = ''; $('confirm-text').value = ''; });
$('publish-form').addEventListener('submit', async event => {
  event.preventDefault();
  if (busy) return;
  if (!ready || isStale()) {
    $('review-error').textContent = 'Live settings changed or the connection was lost. Close this window and reload.';
    return;
  }
  if (requiresConfirmation() && $('confirm-text').value.trim() !== 'PUBLISH') {
    $('review-error').textContent = 'Type PUBLISH to confirm.';
    return;
  }
  const candidate = managed(draft);
  const changes = changesBetween(live, draft);
  const reason = $('publish-reason').value.trim() ||
    (changes.length === 1 ? changes[0].label : `Published ${changes.length} changes`);
  busy = true;
  $('confirm').disabled = $('cancel').disabled = true;
  actionState();
  try {
    validate(candidate, live);
    await backend.publish(candidate, draftRevision, baseline, reason, $('master-key').value);
    $('review').close();
    report('Published through the protected server.');
  } catch (error) {
    $('review-error').textContent = error.message || 'Publishing failed. Reload live settings before retrying.';
  } finally {
    $('master-key').value = '';
    busy = false;
    $('confirm').disabled = $('cancel').disabled = false;
    actionState();
  }
});
$('review').addEventListener('cancel', event => { if (busy) event.preventDefault(); });

if (firebaseConfig.apiKey && firebaseConfig.appId) {
  import('./firebase-backend-v20.js').then(async module => {
    backend = await module.connect();
    $('login').hidden = false;
    $('environment').textContent = 'Private';
    backend.watchUser(listenToAdmin);
  }).catch(error => { $('gate-error').textContent = error.message; });
} else {
  $('gate-copy').textContent = 'Configure the Firebase web app to enable administrator sign-in.';
}

$('maintenance-end').addEventListener('input', event => {
  draft.maintenance_until = event.target.value ? new Date(event.target.value).getTime() : 0;
  draftChanged();
});
window.addEventListener('beforeunload', event => {
  if (busy || (activeRole && !equals(live, draft))) { event.preventDefault(); event.returnValue = ''; }
});

function renderMaintenanceClock() {
  $('maintenance-countdown').textContent = live.maintenance_mode && live.maintenance_until > 0
    ? countdown(live.maintenance_until - Date.now()) : '';
  if (live.maintenance_mode && live.maintenance_until > 0 && live.maintenance_until <= Date.now()) {
    $('maintenance-live').textContent = 'Deadline reached — waiting for server reopening';
  }
}
let clock;
function resumeClock() {
  clearInterval(clock);
  renderMaintenanceClock();
  if (!document.hidden) clock = setInterval(() => { if (activeRole) renderMaintenanceClock(); }, 100);
}
document.addEventListener('visibilitychange', resumeClock);
resumeClock();
