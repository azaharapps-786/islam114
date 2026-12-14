// Validation for a future data-only design package publisher.
// No executable Dart, JavaScript, native code or arbitrary network URLs are accepted.
// This module is not registered as a Firebase endpoint by itself.

const screenIds = new Set([
  'home', 'qibla', 'prayer_times', 'quran', 'tasbeeh', 'calendar',
  'hadith', 'dictionary', 'library', 'dua', 'settings',
]);
const colorKeys = new Set(['primary', 'surface', 'background', 'onSurface', 'accent']);
const assetTypes = new Set(['image/png', 'image/jpeg', 'image/webp']);
const placements = new Set(['top', 'center', 'bottom']);
const layouts = new Set(['classic', 'compact', 'spacious']);
const fontChoices = new Set(['system', 'Lato']);
const maxPackageBytes = 10 * 1024 * 1024;

function object(value, name) {
  if (!value || typeof value !== 'object' || Array.isArray(value) || Object.getPrototypeOf(value) !== Object.prototype) {
    throw new Error(`${name} must be an object`);
  }
}
function keys(value, allowed, name) {
  for (const key of Object.keys(value)) if (!allowed.has(key)) throw new Error(`Unsupported ${name} field: ${key}`);
}
function integer(value, min, max, name) {
  if (!Number.isSafeInteger(value) || value < min || value > max) throw new Error(`Invalid ${name}`);
}

export function validateDesignPackage(input) {
  object(input, 'package');
  keys(input, new Set(['schemaVersion', 'packageId', 'revision', 'assets', 'screens']), 'package');
  if (input.schemaVersion !== 1) throw new Error('Unsupported schema version');
  if (typeof input.packageId !== 'string' || !/^[a-z0-9][a-z0-9_-]{0,63}$/.test(input.packageId)) throw new Error('Invalid package ID');
  integer(input.revision, 1, 2147483647, 'revision');
  object(input.assets, 'assets');
  if (Object.keys(input.assets).length > 30) throw new Error('Too many assets');
  let total = 0;
  for (const [id, asset] of Object.entries(input.assets)) {
    if (!/^[a-z0-9][a-z0-9_-]{0,63}$/.test(id)) throw new Error('Invalid asset ID');
    object(asset, 'asset');
    keys(asset, new Set(['path', 'sha256', 'size', 'mime']), 'asset');
    if (typeof asset.path !== 'string' || !/^assets\/[a-z0-9_-]+\.(png|jpg|jpeg|webp)$/.test(asset.path)) throw new Error('Invalid asset path');
    if (typeof asset.sha256 !== 'string' || !/^[a-f0-9]{64}$/.test(asset.sha256)) throw new Error('Invalid asset digest');
    if (!assetTypes.has(asset.mime)) throw new Error('Unsupported asset type');
    const ext = asset.path.split('.').pop();
    if ((asset.mime === 'image/png' && ext !== 'png') || (asset.mime === 'image/jpeg' && !['jpg', 'jpeg'].includes(ext)) || (asset.mime === 'image/webp' && ext !== 'webp')) throw new Error('Asset type mismatch');
    integer(asset.size, 1, 2 * 1024 * 1024, 'asset size');
    total += asset.size;
  }
  if (total > maxPackageBytes) throw new Error('Package assets exceed size limit');
  object(input.screens, 'screens');
  if (!Object.keys(input.screens).length) throw new Error('At least one screen is required');
  for (const [id, screen] of Object.entries(input.screens)) {
    if (!screenIds.has(id)) throw new Error(`Unsupported screen: ${id}`);
    object(screen, 'screen');
    keys(screen, new Set(['colors', 'font', 'layout', 'backgroundAsset', 'heading', 'placement']), 'screen');
    if (screen.colors !== undefined) {
      object(screen.colors, 'colors');
      keys(screen.colors, colorKeys, 'color');
      for (const color of Object.values(screen.colors)) if (typeof color !== 'string' || !/^#[0-9a-fA-F]{6}$/.test(color)) throw new Error('Colors must use #RRGGBB');
    }
    if (screen.font !== undefined && !fontChoices.has(screen.font)) throw new Error('Unsupported font');
    if (screen.layout !== undefined && !layouts.has(screen.layout)) throw new Error('Unsupported layout');
    if (screen.placement !== undefined && !placements.has(screen.placement)) throw new Error('Unsupported placement');
    if (screen.backgroundAsset !== undefined && (typeof screen.backgroundAsset !== 'string' || !Object.hasOwn(input.assets, screen.backgroundAsset))) throw new Error('Unknown background asset');
    if (screen.heading !== undefined && (typeof screen.heading !== 'string' || screen.heading.trim().length === 0 || screen.heading.length > 100)) throw new Error('Invalid heading');
  }
  return structuredClone(input);
}
