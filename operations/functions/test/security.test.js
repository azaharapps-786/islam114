import {test} from 'node:test';
import assert from 'node:assert/strict';
import {keyMatches, passwordSessionIsFresh} from '../security.js';
const key = 'EXAMPLE-TEST-ONLY-NOT-A-REAL-KEY';
test('Master key must match and cannot be empty or malformed', () => {
  assert.equal(keyMatches(key, key), true);
  for (const input of ['', null, undefined, 42, {}, 'wrong-key-but-long', 'x'.repeat(257)]) {
    assert.equal(keyMatches(input, key), false);
  }
  assert.equal(keyMatches('a'.repeat(16), ''), false);
});
test('Password auth is required; Google and missing tokens are rejected', () => {
  const now = 1800000000000;
  for (const provider of ['google.com', 'anonymous', 'custom', undefined]) {
    assert.equal(passwordSessionIsFresh({token: {auth_time: now / 1000, firebase: {sign_in_provider: provider}}}, now), false);
  }
  assert.equal(passwordSessionIsFresh(null, now), false);
});
test('Old or invalid authentication timestamps are rejected', () => {
  const now = 1800000000000;
  const auth = auth_time => ({token: {auth_time, firebase: {sign_in_provider: 'password'}}});
  assert.equal(passwordSessionIsFresh(auth(now / 1000), now), true);
  assert.equal(passwordSessionIsFresh(auth(now / 1000 - 3601), now), false);
  assert.equal(passwordSessionIsFresh(auth(undefined), now), false);
  assert.equal(passwordSessionIsFresh(auth(now / 1000 + 1000), now), false);
});
