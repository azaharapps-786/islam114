import test from 'node:test';
import assert from 'node:assert/strict';
import {validateDesignPackage} from '../design-package.js';

const valid = () => ({
  schemaVersion: 1, packageId: 'winter_240', revision: 1,
  assets: {bg: {path: 'assets/qibla.webp', sha256: 'a'.repeat(64), size: 4096, mime: 'image/webp'}},
  screens: {qibla: {colors: {primary: '#123456'}, font: 'Lato', layout: 'classic', backgroundAsset: 'bg', heading: 'Qibla', placement: 'center'}},
});

test('accepts a data-only package and returns an independent copy', () => {
  const input = valid();
  const copy = validateDesignPackage(input);
  input.screens.qibla.heading = 'Changed';
  assert.equal(copy.screens.qibla.heading, 'Qibla');
});
test('rejects executable, external, and traversal assets', () => {
  for (const path of ['https://example.com/a.png', '../a.png', 'assets/main.js']) {
    const p = valid(); p.assets.bg.path = path;
    assert.throws(() => validateDesignPackage(p));
  }
});
test('rejects malformed digests, large assets, and unrecognised fields', () => {
  for (const change of [p => p.assets.bg.sha256 = 'bad', p => p.assets.bg.size = 3 * 1024 * 1024, p => p.screens.qibla.code = 'run']) {
    const p = valid(); change(p); assert.throws(() => validateDesignPackage(p));
  }
});
test('rejects unknown screens, color formats and asset references', () => {
  for (const change of [p => p.screens.unknown = {}, p => p.screens.qibla.colors.primary = 'red', p => p.screens.qibla.backgroundAsset = 'missing']) {
    const p = valid(); change(p); assert.throws(() => validateDesignPackage(p));
  }
});
test('rejects incompatible schema versions and bad image types', () => {
  const p = valid(); p.schemaVersion = 2; assert.throws(() => validateDesignPackage(p));
  const q = valid(); q.assets.bg.mime = 'image/jpeg'; assert.throws(() => validateDesignPackage(q));
});
