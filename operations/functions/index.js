import {initializeApp} from 'firebase-admin/app';
import {FieldValue, getFirestore} from 'firebase-admin/firestore';
import {onCall, HttpsError} from 'firebase-functions/v2/https';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {defineSecret} from 'firebase-functions/params';
import {keyMatches, passwordSessionIsFresh} from './security.js';
import {managed, restrictedChanges} from './shared/state.js';
import {prepareChange} from './policy.js';

initializeApp();
const db = getFirestore();
const masterKey = defineSecret('ISLAM114_MASTER_KEY');
const current = db.doc('app_config/current');

async function takeQuota(uid, name, maximum, windowMs) {
  const ref = db.doc(`admin_rate_limits/${uid}_${name}`);
  return db.runTransaction(async tx => {
    const data = (await tx.get(ref)).data() ?? {};
    const now = Date.now();
    const sameWindow = Number.isFinite(data.started) && now - data.started < windowMs;
    const count = sameWindow ? (data.count ?? 0) : 0;
    if (count >= maximum) throw new HttpsError('resource-exhausted', 'Too many attempts. Wait before trying again. Reopening access does not require a master key.');
    tx.set(ref, {started: sameWindow ? data.started : now, count: count + 1});
  });
}

export const publishConfig = onCall({region: 'asia-south1', secrets: [masterKey], maxInstances: 3, timeoutSeconds: 30}, async request => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  if (!passwordSessionIsFresh(request.auth, Date.now())) {
    throw new HttpsError('unauthenticated', 'Use a fresh administrator password session. Sign out and sign in again.');
  }
  const uid = request.auth.uid;
  const roleRef = db.doc(`admin_users/${uid}`);
  const role = (await roleRef.get()).data()?.role;
  if (!['owner', 'admin'].includes(role)) throw new HttpsError('permission-denied', 'Administrator access required.');
  await takeQuota(uid, 'publish', 30, 60000);
  const data = request.data;
  if (!data || typeof data !== 'object' || JSON.stringify(data).length > 100000) throw new HttpsError('invalid-argument', 'Invalid publish request.');
  const event = db.collection('admin_config_history').doc();
  // Determine which key check is needed from a server read, never a client flag.
  const initial = (await current.get()).data();
  if (!initial) throw new HttpsError('failed-precondition', 'Create app_config/current before publishing.');
  let verified = false;
  try {
    if (restrictedChanges(managed(initial), managed(data.candidate)).length) {
      if (role !== 'owner') throw new HttpsError('permission-denied', 'Only the owner can enable blocking controls.');
      await takeQuota(uid, 'master', 5, 15 * 60000);
      verified = keyMatches(data.masterKey, masterKey.value());
      if (!verified) throw new HttpsError('permission-denied', 'Master key was not accepted.');
    }
    await db.runTransaction(async tx => {
      const [snapshot, roleSnapshot] = await Promise.all([tx.get(current), tx.get(roleRef)]);
      if (!snapshot.exists) throw new HttpsError('failed-precondition', 'Live configuration is missing.');
      const before = snapshot.data();
      // Recheck role and all restrictions inside the transaction to avoid permission races.
      const change = prepareChange({role: roleSnapshot.data()?.role, before,
        candidate: data.candidate, expectedRevision: data.expectedRevision,
        expectedSettings: data.expectedSettings, reason: data.reason,
        now: Date.now(), masterVerified: verified});
      tx.update(current, {...change.next, admin_revision: change.revision,
        admin_change_id: event.id, updated_at: FieldValue.serverTimestamp()});
      tx.set(event, {before: managed(before), after: change.next, revision: change.revision,
        actor_uid: uid, reason: change.reason, restricted: change.restricted,
        created_at: FieldValue.serverTimestamp()});
    });
    return {published: true, changeId: event.id};
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    // Validation/conflict messages contain no credentials or key material.
    throw new HttpsError('failed-precondition', error.message ?? 'Publishing failed.');
  }
});

// Releases maintenance for older app builds which do not understand the end-time field.
export const expireMaintenance = onSchedule({schedule: '* * * * *', region: 'asia-south1', maxInstances: 1}, async () => {
  const event = db.collection('admin_config_history').doc();
  await db.runTransaction(async tx => {
    const snapshot = await tx.get(current);
    const before = snapshot.data();
    if (!before?.maintenance_mode || !Number.isSafeInteger(before.maintenance_until) ||
        before.maintenance_until <= 0 || before.maintenance_until > Date.now()) return;
    const revision = (before.admin_revision ?? 0) + 1;
    const after = {...managed(before), maintenance_mode: false};
    tx.update(current, {...after, admin_revision: revision, admin_change_id: event.id, updated_at: FieldValue.serverTimestamp()});
    tx.set(event, {before: managed(before), after, revision, actor_uid: 'system', reason: 'Maintenance end time reached', created_at: FieldValue.serverTimestamp()});
  });
});
