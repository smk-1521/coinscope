/**
 * Decides where each answer comes from, in this order:
 *   1. fresh cache        -> source "cache"
 *   2. CoinGecko          -> source "live"   (then cached)
 *   3. expired cache      -> source "stale"  (CoinGecko failed)
 *   4. bundled sample data-> source "mock"   (CoinGecko failed, nothing cached)
 * A 404 from CoinGecko is passed on as a 404; it is not hidden by sample data.
 */
const { TtlCache } = require('./ttlCache');
const { UpstreamError } = require('./coingeckoClient');
const normalize = require('./normalize');
const mock = require('./mockData');
const { HttpError } = require('../middleware/errors');

function createMarketService({ client, cacheTtl, useMockData = false, cache = new TtlCache(), logger = console }) {
  async function resolve({ key, ttl, loadLive, loadMock, notFoundMessage }) {
    if (useMockData) {
      const data = loadMock();
      if (data == null) throw new HttpError(404, notFoundMessage);
      return { data, meta: { source: 'mock' } };
    }

    try {
      const entry = await cache.wrap(key, ttl, loadLive);
      return {
        data: entry.value,
        meta: { source: entry.hit ? 'cache' : 'live', fetchedAt: new Date(entry.storedAt).toISOString() },
      };
    } catch (err) {
      if (err instanceof UpstreamError && err.status === 404) {
        throw new HttpError(404, notFoundMessage);
      }
      logger.warn(`[coingecko] ${key}: ${err.message}. Falling back.`);

      const stale = cache.getStale(key);
      if (stale) {
        return { data: stale.value, meta: { source: 'stale', fetchedAt: new Date(stale.storedAt).toISOString() } };
      }
      const data = loadMock();
      if (data != null) return { data, meta: { source: 'mock' } };

      throw new HttpError(503, 'Market data is temporarily unavailable. Please try again shortly.');
    }
  }

  return {
    getMarkets({ page = 1, perPage = 100 } = {}) {
      return resolve({
        key: `markets:${page}:${perPage}`,
        ttl: cacheTtl.markets,
        loadLive: async () => (await client.markets({ page, perPage })).map(normalize.normalizeMarketCoin),
        loadMock: () => mock.getMarkets({ page, perPage }),
        notFoundMessage: 'Page not found',
      });
    },

    getMarketsByIds(ids) {
      if (!ids.length) return Promise.resolve({ data: [], meta: { source: 'local' } });
      const sorted = [...ids].sort();
      return resolve({
        key: `markets:ids:${sorted.join(',')}`,
        ttl: cacheTtl.markets,
        loadLive: async () =>
          (await client.markets({ ids: sorted, perPage: Math.min(250, sorted.length) })).map(
            normalize.normalizeMarketCoin,
          ),
        loadMock: () => mock.getMarkets({ ids: sorted, perPage: 250 }),
        notFoundMessage: 'Coins not found',
      });
    },

    getCoin(id) {
      return resolve({
        key: `coin:${id}`,
        ttl: cacheTtl.detail,
        loadLive: async () => normalize.normalizeCoinDetail(await client.coin(id)),
        loadMock: () => mock.getCoinDetail(id),
        notFoundMessage: `Coin "${id}" not found`,
      });
    },

    getChart(id, days) {
      return resolve({
        key: `chart:${id}:${days}`,
        ttl: cacheTtl.chart,
        loadLive: async () => normalize.normalizeChart(await client.marketChart(id, days)),
        loadMock: () => mock.getChart(id, days),
        notFoundMessage: `Coin "${id}" not found`,
      });
    },

    getGlobal() {
      return resolve({
        key: 'global',
        ttl: cacheTtl.global,
        loadLive: async () => normalize.normalizeGlobal(await client.global()),
        loadMock: () => mock.getGlobal(),
        notFoundMessage: 'Not found',
      });
    },
  };
}

module.exports = { createMarketService };
