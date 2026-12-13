export const features = [
  ['qibla', 'Qibla', 'Direction to the Kaaba'],
  ['namaz_times', 'Prayer times', 'Daily salah schedule'],
  ['quran', 'Quran reader', 'Surah list and reading'],
  ['tasbeeh', 'Tasbeeh', 'Dhikr counter'],
  ['calendar', 'Hijri calendar', 'Dates and events'],
  ['hadith', 'Hadith', 'Sahih al-Bukhari collection'],
  ['dictionary', 'Quran dictionary', 'Word lookup'],
  ['amal_namah', 'Amal Namah', 'Personal journal'],
  ['bookmarks', 'Bookmarks', 'Saved verses'],
  ['library', 'Islamic library', 'Reading collection'],
  ['dua', 'Rabbana duas', 'Supplications from the Quran'],
  ['niyat', 'Prayer intentions', 'Niyat for salah'],
  ['allah_names', 'Names of Allah', 'Asma ul Husna'],
  ['darood', 'Darood', 'Salawat and blessings'],
];

const featureKeys = new Set([...features.map(([id]) => id), 'settings', 'more_options']);
const defaults = {
  disabled_features: {},
  feature_notices: {},
  banner_enabled: false,
  banner_message: '',
  banner_type: 'info',
  maintenance_mode: false,
  maintenance_message: '',
  maintenance_until: 0,
  force_update: false,
  force_update_message: '',
  min_supported_version: '1.0.0',
  update_url: '',
};
export const managedKeys = Object.keys(defaults);

export function managed(data = {}) {
  return Object.fromEntries(managedKeys.map(key => [key, structuredClone(data[key] ?? defaults[key])]));
}

export function validate(config, baseline = null) {
  for (const key of ['banner_enabled', 'maintenance_mode', 'force_update']) {
    if (typeof config[key] !== 'boolean') throw new Error('Invalid switch value.');
  }
  for (const key of ['banner_message', 'maintenance_message', 'force_update_message']) {
    if (typeof config[key] !== 'string' || config[key].length > 500) throw new Error('Messages must be at most 500 characters.');
  }
  if (!['info', 'warning', 'success'].includes(config.banner_type)) {
    throw new Error('Choose a supported banner type.');
  }
  for (const [name, predicate] of [
    ['disabled_features', value => typeof value === 'boolean'],
    ['feature_notices', value => typeof value === 'string' && value.length <= 500],
  ]) {
    if (!config[name] || typeof config[name] !== 'object' || Array.isArray(config[name])) {
      throw new Error(`Invalid map: ${name}.`);
    }
    for (const [key, value] of Object.entries(config[name])) {
      if (baseline && Object.hasOwn(baseline[name] ?? {}, key) && JSON.stringify(baseline[name][key]) === JSON.stringify(value)) continue;
      if (!featureKeys.has(key) || !predicate(value)) throw new Error(`Invalid feature or notice: ${name}.${key}`);
    }
  }
  if (!Number.isSafeInteger(config.maintenance_until) || config.maintenance_until < 0 || config.maintenance_until >= 8640000000000000) throw new Error('Invalid maintenance end time.');
  if (config.banner_enabled && !config.banner_message.trim()) throw new Error('Write a banner message first.');
  if (config.maintenance_mode && !config.maintenance_message.trim()) throw new Error('Write a maintenance message first.');
  if (typeof config.min_supported_version !== 'string' || !/^\d{1,5}\.\d{1,5}\.\d{1,5}(?:\.\d{1,5})?$/.test(config.min_supported_version)) {
    throw new Error('Use a three-part or four-part minimum version, for example 2.3.0.26.');
  }
  if (typeof config.update_url !== 'string' || config.update_url.length > 500) throw new Error('Invalid update URL.');
  if (config.update_url) {
    let url;
    try { url = new URL(config.update_url); } catch { throw new Error('Enter a valid HTTPS update URL.'); }
    if (url.protocol !== 'https:' || !url.hostname || url.username || url.password) throw new Error('Enter a public HTTPS update URL.');
  }
  if (config.force_update && (!config.force_update_message.trim() || !config.update_url)) {
    throw new Error('A required update needs a message and a public HTTPS download link.');
  }
}

export function equals(a, b) {
  return changesBetween(a, b).length === 0;
}

const fieldLabels = {
  banner_enabled: 'In-app banner',
  banner_message: 'Banner message',
  banner_type: 'Banner tone',
  maintenance_mode: 'Maintenance mode',
  maintenance_message: 'Maintenance message',
  maintenance_until: 'Maintenance estimated end',
  force_update: 'Required update',
  force_update_message: 'Update message',
  min_supported_version: 'Minimum version',
  update_url: 'Update link',
};

const featureNames = new Map(features.map(([id, name]) => [id, name]));

function entries(configs) {
  const paths = [];
  for (const key of managedKeys) {
    if (key === 'disabled_features' || key === 'feature_notices') {
      const featureIds = new Set(configs.flatMap(config => Object.keys(config[key])));
      for (const id of featureIds) paths.push([key, id]);
    } else paths.push([key]);
  }
  return paths.map(([key, id]) => {
    const label = id === undefined
      ? fieldLabels[key]
      : `${featureNames.get(id) ?? id}${key === 'feature_notices' ? ' notice' : ' availability'}`;
    const empty = key === 'disabled_features' ? false : '';
    return {
      key,
      id,
      label,
      values: configs.map(config => id === undefined ? config[key] : (config[key][id] ?? empty)),
    };
  });
}

function display(key, value) {
  if (key === 'maintenance_until') return value ? new Date(value).toISOString() : 'No end time';
  if (key === 'disabled_features') return value ? 'Paused' : 'Available';
  if (typeof value === 'boolean') return value ? 'On' : 'Off';
  return value || (key === 'feature_notices' ? 'Default notice' : 'Empty');
}

export function changesBetween(before, after) {
  return entries([before, after])
    .filter(({ values: [a, b] }) => a !== b)
    .map(({ key, label, values: [a, b] }) => ({
      label,
      before: display(key, a),
      after: display(key, b),
    }));
}

export function mergeDraft(base, draft, live, keepConflicts = false) {
  const merged = managed(live);
  const conflicts = [];
  for (const { key, id, label, values: [original, local, remote] } of entries([base, draft, live])) {
    if (local === original || local === remote) continue;
    if (remote !== original) {
      conflicts.push({ label, before: display(key, remote), after: display(key, local) });
      if (!keepConflicts) continue;
    }
    if (id === undefined) merged[key] = local;
    else merged[key][id] = local;
  }
  return { merged, conflicts };
}

// Used for both review warnings and trusted-server authorization.
export function restrictedChanges(before, after) {
  const reasons = [];
  if (after.maintenance_mode && ['maintenance_mode', 'maintenance_message', 'maintenance_until']
      .some(key => before[key] !== after[key])) reasons.push('maintenance');
  if (after.force_update && ['force_update', 'min_supported_version', 'update_url', 'force_update_message']
      .some(key => before[key] !== after[key])) reasons.push('required update');
  for (const [key, paused] of Object.entries(after.disabled_features)) {
    if (paused === true && before.disabled_features[key] !== true) reasons.push(`pause ${key}`);
  }
  return reasons;
}

export function countdown(milliseconds) {
  const ms = Math.max(0, Math.floor(milliseconds));
  const two = value => String(value).padStart(2, '0');
  return `${two(Math.floor(ms / 3600000))}:${two(Math.floor(ms / 60000) % 60)}:${two(Math.floor(ms / 1000) % 60)}:${String(ms % 1000).padStart(3, '0')}`;
}
