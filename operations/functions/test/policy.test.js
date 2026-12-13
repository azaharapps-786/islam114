import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {managed, restrictedChanges, equals} from '../shared/state.js';
import {prepareChange} from '../policy.js';

const now = 1800000000000;
function request(change = {}, overrides = {}) {
  const before = {...managed(), admin_revision: 7};
  return {role: 'owner', before, candidate: managed({...before, banner_message: 'Welcome', ...change}), expectedRevision: 7,
    expectedSettings: managed(before), reason: 'Test publication', now, masterVerified: false, ...overrides};
}

test('Server and browser validation modules stay identical', () => {
  assert.equal(readFileSync(new URL('../shared/state.js', import.meta.url), 'utf8'),
    readFileSync(new URL('../../admin/state-v20.js', import.meta.url), 'utf8'));
});
test('An ordinary admin can publish a non-blocking banner', () => {
  assert.equal(prepareChange(request({banner_enabled: true}, {role: 'admin'})).revision, 8);
});
test('Unapproved accounts cannot publish', () => {
  for (const role of [null, undefined, 'viewer', 'owner ']) assert.throws(() => prepareChange(request({}, {role})), /access required/);
});
test('Maintenance cannot be enabled without the master key', () => {
  assert.throws(() => prepareChange(request({maintenance_mode: true, maintenance_message: 'Upgrade', maintenance_until: now + 60000})), /master key/);
});
test('An admin cannot enable maintenance even with a verified key', () => {
  assert.throws(() => prepareChange(request({maintenance_mode: true, maintenance_message: 'Upgrade', maintenance_until: now + 60000}, {role: 'admin', masterVerified: true})), /Owner/);
});
test('Owner and verified master key can approve timed maintenance', () => {
  assert.equal(prepareChange(request({maintenance_mode: true, maintenance_message: 'Upgrade', maintenance_until: now + 60000}, {masterVerified: true})).next.maintenance_mode, true);
});
test('Expired, absent or excessive maintenance deadlines are rejected', () => {
  for (const maintenance_until of [0, now, now - 1, now + 86400001]) {
    assert.throws(() => prepareChange(request({maintenance_mode: true, maintenance_message: 'Upgrade', maintenance_until}, {masterVerified: true})), /end time/);
  }
});
test('Maintenance extension also requires owner master-key approval', () => {
  const before = {...managed({maintenance_mode: true, maintenance_message: 'Upgrade', maintenance_until: now + 60000}), admin_revision: 7};
  assert.throws(() => prepareChange(request({}, {before, expectedSettings: managed(before), candidate: {...managed(before), maintenance_until: now + 120000}})), /master key/);
});
test('Reopening maintenance and removing update blocks need no master key', () => {
  const before = {...managed({maintenance_mode: true, force_update: true, maintenance_message: 'Upgrade', maintenance_until: now + 60000}), admin_revision: 7};
  const candidate = {...managed(before), maintenance_mode: false, force_update: false};
  assert.deepEqual(prepareChange(request({}, {role: 'admin', before, expectedSettings: managed(before), candidate})).restricted, []);
});
test('Feature pauses require a key, reopening does not', () => {
  assert.throws(() => prepareChange(request({disabled_features: {qibla: true}})), /master key/);
  const before = {...managed({disabled_features: {qibla: true}}), admin_revision: 7};
  assert.deepEqual(restrictedChanges(managed(before), managed({disabled_features: {qibla: false}})), []);
});
test('Force update and changing its live minimum require key approval', () => {
  const change = {force_update: true, force_update_message: 'Update', update_url: 'https://github.com/azaharapps-786/islam114/releases', min_supported_version: '2.3.0.26'};
  assert.throws(() => prepareChange(request(change)), /master key/);
  assert.equal(prepareChange(request(change, {masterVerified: true})).next.min_supported_version, '2.3.0.26');
});
test('Concurrent revision or managed-setting changes reject stale publication', () => {
  assert.throws(() => prepareChange(request({}, {expectedRevision: 6})), /live settings changed/);
  assert.throws(() => prepareChange(request({}, {expectedSettings: managed({banner_message: 'Other edit'})})), /live settings changed/);
});
test('Malformed values and empty change notes are rejected', () => {
  assert.throws(() => prepareChange(request({maintenance_until: 'tomorrow'})), /end time/);
  assert.throws(() => prepareChange(request({}, {reason: ''})), /change note/);
});
test('Unknown new feature controls are rejected', () => {
  assert.throws(() => prepareChange(request({disabled_features: {random: true}}, {masterVerified: true})), /Invalid feature/);
});
test('Unchanged legacy fields are preserved in unrelated changes', () => {
  const before = {...managed({feature_notices: {legacy: 42}}), admin_revision: 7};
  const candidate = {...managed(before), banner_message: 'Welcome'};
  assert.equal(prepareChange(request({}, {before, expectedSettings: managed(before), candidate})).next.feature_notices.legacy, 42);
});
test('No-op publications do not create revisions', () => {
  assert.throws(() => prepareChange(request({}, {candidate: managed()})), /No changes/);
});
