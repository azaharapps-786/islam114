import { test } from 'node:test';
import assert from 'node:assert/strict';
import { managed, equals, validate, changesBetween, mergeDraft, countdown } from './admin/state-v20.js';

test('Qibla can be paused with its own notice', () => {
  const original = managed();
  const draft = managed(original);
  draft.disabled_features.qibla = true;
  draft.feature_notices.qibla = 'Compass is being checked.';
  validate(draft);
  assert.equal(equals(original, draft), false);
  assert.deepEqual(original.feature_notices, {});
});

test('required updates need a valid version, message and HTTPS URL', () => {
  const draft = managed({ force_update: true });
  assert.throws(() => validate(draft), /download link/);
  draft.force_update_message = 'Install the latest build.';
  draft.update_url = 'http://example.org/release';
  assert.throws(() => validate(draft), /HTTPS/);
  draft.update_url = 'https://example.org/release';
  draft.min_supported_version = '2.2';
  assert.throws(() => validate(draft), /three-part/);
  draft.min_supported_version = '2.2.0';
  validate(draft);
});

test('reject invalid notices and flags', () => {
  assert.throws(() => validate(managed({ feature_notices: { qibla: 5 } })), /Invalid feature/);
  assert.throws(() => validate(managed({ disabled_features: { bogus: true } })), /Invalid feature/);
  assert.throws(() => validate(managed({ banner_enabled: true })), /banner message/);
});

test('rollback yields an independent copy', () => {
  const before = managed({ disabled_features: { qibla: true } });
  const restored = managed(before);
  restored.disabled_features.qibla = false;
  assert.equal(before.disabled_features.qibla, true);
});

test('independent edits to feature notices and access survive a concurrent change', () => {
  const base = managed();
  const local = managed({ disabled_features: { qibla: true }, feature_notices: { qibla: 'Compass check.' } });
  const remote = managed({ banner_enabled: true, banner_message: 'Scheduled update', disabled_features: { tasbeeh: true } });
  const { merged, conflicts } = mergeDraft(base, local, remote);
  assert.deepEqual(conflicts, []);
  assert.equal(merged.banner_message, 'Scheduled update');
  assert.deepEqual(merged.disabled_features, { tasbeeh: true, qibla: true });
  assert.equal(merged.feature_notices.qibla, 'Compass check.');
});

test('same-field conflicts are displayed and only applied with an explicit choice', () => {
  const base = managed({ feature_notices: { qibla: 'Original' } });
  const local = managed({ feature_notices: { qibla: 'My edit' } });
  const remote = managed({ feature_notices: { qibla: 'Another editor' } });
  const { merged, conflicts } = mergeDraft(base, local, remote);
  assert.equal(merged.feature_notices.qibla, 'Another editor');
  assert.deepEqual(conflicts, [{ label: 'Qibla notice', before: 'Another editor', after: 'My edit' }]);
  assert.equal(mergeDraft(base, local, remote, true).merged.feature_notices.qibla, 'My edit');
});

test('resetting an unset pause flag produces no publishable changes', () => {
  assert.equal(equals(managed(), managed({ disabled_features: { qibla: false } })), true);
  assert.deepEqual(changesBetween(managed(), managed({
    maintenance_mode: true, maintenance_message: 'Checking access.'
  })), [
    { label: 'Maintenance mode', before: 'Off', after: 'On' },
    { label: 'Maintenance message', before: 'Empty', after: 'Checking access.' },
  ]);
});

test('legacy feature entries survive unrelated edits without weakening validation of new entries', () => {
 const base = managed({disabled_features:{legacy:true},feature_notices:{legacy:42}});
 const draft = managed(base);
 draft.disabled_features.qibla = true;
 validate(draft, base);
 assert.equal(draft.feature_notices.legacy,42);
 draft.feature_notices.qibla = 42;
 assert.throws(()=>validate(draft,base), /feature_notices.qibla/);
});

test('maintenance countdown clamps negative values and formats milliseconds', () => {
 assert.equal(countdown(3723004), '01:02:03:004');
 assert.equal(countdown(-1), '00:00:00:000');
 assert.equal(countdown(86400000), '24:00:00:000');
});
