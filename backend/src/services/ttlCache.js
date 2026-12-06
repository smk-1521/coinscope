/**
 * Small in-memory cache with a time-to-live per entry.
 *
 * - get()      returns a value only while it is fresh.
 * - getStale() returns the last value even after it expired, so we can
 *              still answer when CoinGecko is down or rate-limiting us.
 * - wrap()     runs a loader once per key, even if many requests arrive at
 *              the same moment (they share one upstream call).
 */
class TtlCache {
  constructor({ now = () => Date.now(), maxEntries = 500 } = {}) {
    this.now = now;
    this.maxEntries = maxEntries;
    this.entries = new Map();
    this.inFlight = new Map();
  }

  get(key) {
    const entry = this.entries.get(key);
    if (!entry || entry.expiresAt <= this.now()) return undefined;
    return entry;
  }

  getStale(key) {
    return this.entries.get(key);
  }

  set(key, value, ttlSeconds) {
    if (this.entries.size >= this.maxEntries && !this.entries.has(key)) {
      // Drop the oldest entry (Maps keep insertion order).
      const oldestKey = this.entries.keys().next().value;
      this.entries.delete(oldestKey);
    }
    const storedAt = this.now();
    const entry = { value, storedAt, expiresAt: storedAt + ttlSeconds * 1000 };
    this.entries.delete(key);
    this.entries.set(key, entry);
    return entry;
  }

  /** Fresh cached entry, or run loader() once and cache its result. */
  async wrap(key, ttlSeconds, loader) {
    const fresh = this.get(key);
    if (fresh) return { ...fresh, hit: true };

    if (this.inFlight.has(key)) return this.inFlight.get(key);

    const promise = (async () => {
      try {
        const value = await loader();
        return { ...this.set(key, value, ttlSeconds), hit: false };
      } finally {
        this.inFlight.delete(key);
      }
    })();
    this.inFlight.set(key, promise);
    return promise;
  }

  clear() {
    this.entries.clear();
    this.inFlight.clear();
  }
}

module.exports = { TtlCache };
