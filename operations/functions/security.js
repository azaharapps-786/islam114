import {createHash, timingSafeEqual} from 'node:crypto';

export function keyMatches(input, expected) {
  if (typeof input !== 'string' || typeof expected !== 'string' || input.length < 16 || input.length > 256 || expected.length < 16) return false;
  const digest = value => createHash('sha256').update(value, 'utf8').digest();
  return timingSafeEqual(digest(input), digest(expected));
}

export function passwordSessionIsFresh(auth, nowMs) {
  const when = auth?.token?.auth_time;
  return auth?.token?.firebase?.sign_in_provider === 'password' &&
    Number.isFinite(when) && when <= nowMs / 1000 + 60 && nowMs / 1000 - when <= 3600;
}
