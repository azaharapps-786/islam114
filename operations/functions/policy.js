import {managed, validate, equals, restrictedChanges} from './shared/state.js';

export function prepareChange({role, before, candidate, expectedRevision, expectedSettings, reason, now, masterVerified}) {
  if (!['owner', 'admin'].includes(role)) throw new Error('Administrator access required.');
  if (!candidate || typeof candidate !== 'object' || Array.isArray(candidate)) throw new Error('Invalid configuration.');
  if (!Number.isSafeInteger(expectedRevision) || expectedRevision < 0) throw new Error('Invalid revision.');
  const revision = before.admin_revision ?? 0;
  if (revision !== expectedRevision || !equals(managed(before), managed(expectedSettings))) {
    throw new Error('The live settings changed. Sync your draft before publishing.');
  }
  if (typeof reason !== 'string' || !reason.trim() || reason.length > 160) throw new Error('Write a change note of 1–160 characters.');
  const next = managed(candidate);
  validate(next, managed(before));
  if (equals(managed(before), next)) throw new Error('No changes to publish.');
  if (next.maintenance_mode && (next.maintenance_until <= now || next.maintenance_until > now + 24 * 60 * 60 * 1000)) {
    throw new Error('Maintenance needs an end time within the next 24 hours.');
  }
  const restricted = restrictedChanges(managed(before), next);
  if (restricted.length && (role !== 'owner' || !masterVerified)) {
    throw new Error('Owner access and the master key are required for blocking changes.');
  }
  return {next, revision: revision + 1, restricted, reason: reason.trim()};
}
