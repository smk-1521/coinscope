/**
 * Watchlist kept in a JSON file: { "ids": ["bitcoin", "ethereum"] }.
 * Enough for a single-user demo; swap for SQLite/Postgres to add accounts.
 * Writes go to a temp file first and are then renamed, so a crash
 * mid-write cannot leave a half-written file behind.
 */
const fs = require('fs/promises');
const path = require('path');

function createWatchlistStore(filePath) {
  let ids = null; // loaded lazily
  let queue = Promise.resolve(); // serialises writes

  async function load() {
    if (ids) return ids;
    try {
      const parsed = JSON.parse(await fs.readFile(filePath, 'utf8'));
      ids = Array.isArray(parsed.ids) ? parsed.ids.filter((x) => typeof x === 'string') : [];
    } catch (err) {
      if (err.code !== 'ENOENT') console.warn(`[watchlist] could not read ${filePath}: ${err.message}`);
      ids = [];
    }
    return ids;
  }

  async function persist() {
    await fs.mkdir(path.dirname(filePath), { recursive: true });
    const tmp = `${filePath}.tmp`;
    await fs.writeFile(tmp, JSON.stringify({ ids }, null, 2));
    await fs.rename(tmp, filePath);
  }

  function serialised(task) {
    const run = queue.then(task, task);
    queue = run.catch(() => {});
    return run;
  }

  return {
    async list() {
      return [...(await load())];
    },
    add(id) {
      return serialised(async () => {
        await load();
        const added = !ids.includes(id);
        if (added) {
          ids.push(id);
          await persist();
        }
        return { ids: [...ids], added };
      });
    },
    remove(id) {
      return serialised(async () => {
        await load();
        const removed = ids.includes(id);
        if (removed) {
          ids = ids.filter((x) => x !== id);
          await persist();
        }
        return { ids: [...ids], removed };
      });
    },
  };
}

module.exports = { createWatchlistStore };
