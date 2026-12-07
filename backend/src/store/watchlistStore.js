/**
 * Watchlists kept in a JSON file, one list per device:
 *   { "devices": { "<device id>": ["bitcoin", "ethereum"] } }
 *
 * The app has no login, so each install creates a random device id and sends
 * it with every request. That keeps one person's stars separate from
 * another's. Swap this file for SQLite/Postgres to add real accounts.
 *
 * Writes go to a temp file first and are then renamed, so a crash mid-write
 * cannot leave a half-written file behind.
 */
const fs = require('fs/promises');
const path = require('path');

const MAX_DEVICES = 10000;
const MAX_COINS_PER_DEVICE = 200;

function createWatchlistStore(filePath) {
  let devices = null; // Map<deviceId, string[]>, loaded lazily
  let queue = Promise.resolve(); // serialises writes

  async function load() {
    if (devices) return devices;
    devices = new Map();
    try {
      const parsed = JSON.parse(await fs.readFile(filePath, 'utf8'));
      const stored = parsed && typeof parsed.devices === 'object' ? parsed.devices : {};
      for (const [id, ids] of Object.entries(stored)) {
        if (Array.isArray(ids)) devices.set(id, ids.filter((x) => typeof x === 'string'));
      }
    } catch (err) {
      if (err.code !== 'ENOENT') console.warn(`[watchlist] could not read ${filePath}: ${err.message}`);
    }
    return devices;
  }

  async function persist() {
    await fs.mkdir(path.dirname(filePath), { recursive: true });
    const tmp = `${filePath}.tmp`;
    await fs.writeFile(tmp, JSON.stringify({ devices: Object.fromEntries(devices) }, null, 2));
    await fs.rename(tmp, filePath);
  }

  function serialised(task) {
    const run = queue.then(task, task);
    queue = run.catch(() => {});
    return run;
  }

  return {
    async list(deviceId) {
      await load();
      return [...(devices.get(deviceId) || [])];
    },

    /** Returns { ids, added }, or { ids, added: false, full: true } at the limits. */
    add(deviceId, coinId) {
      return serialised(async () => {
        await load();
        const ids = devices.get(deviceId) || [];
        if (ids.includes(coinId)) return { ids: [...ids], added: false };
        const newDevice = !devices.has(deviceId);
        if (ids.length >= MAX_COINS_PER_DEVICE || (newDevice && devices.size >= MAX_DEVICES)) {
          return { ids: [...ids], added: false, full: true };
        }
        devices.set(deviceId, [...ids, coinId]);
        await persist();
        return { ids: [...devices.get(deviceId)], added: true };
      });
    },

    remove(deviceId, coinId) {
      return serialised(async () => {
        await load();
        const ids = devices.get(deviceId) || [];
        if (!ids.includes(coinId)) return { ids: [...ids], removed: false };
        const remaining = ids.filter((x) => x !== coinId);
        if (remaining.length) devices.set(deviceId, remaining);
        else devices.delete(deviceId);
        await persist();
        return { ids: remaining, removed: true };
      });
    },
  };
}

module.exports = { createWatchlistStore, MAX_COINS_PER_DEVICE };
