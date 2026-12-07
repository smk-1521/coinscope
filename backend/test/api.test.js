const { test, beforeEach, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('fs');
const os = require('os');
const path = require('path');

const { createApp } = require('../src/app');
const { createCoinGeckoClient } = require('../src/services/coingeckoClient');
const { createMarketService } = require('../src/services/marketService');
const { createWatchlistStore } = require('../src/store/watchlistStore');
const { TtlCache } = require('../src/services/ttlCache');

const quietLogger = { warn() {}, log() {} };
const TTL = { markets: 60, detail: 60, chart: 60, global: 60 };

const liveBitcoin = {
  id: 'bitcoin',
  symbol: 'btc',
  name: 'Bitcoin',
  image: 'https://example.com/btc.png',
  current_price: 50000,
  market_cap: 1e12,
  market_cap_rank: 1,
  total_volume: 3e10,
  price_change_percentage_24h: 2.5,
  circulating_supply: 19e6,
  total_supply: 21e6,
  max_supply: 21e6,
};

/** A fake fetch: routes CoinGecko paths to handlers and counts calls. */
function fakeFetch(handlers) {
  const calls = [];
  const fn = async (url) => {
    const u = new URL(url);
    calls.push(u.pathname + u.search);
    const path_ = u.pathname.replace('/api/v3', '');
    for (const [pattern, handler] of handlers) {
      if (pattern.test(path_)) {
        const { status = 200, body = {} } = handler(u);
        return { ok: status < 400, status, json: async () => body };
      }
    }
    return { ok: false, status: 404, json: async () => ({}) };
  };
  fn.calls = calls;
  return fn;
}

const failingFetch = async () => {
  throw new Error('network down');
};

let tmpDir;
let server;
let baseUrl;
let clock;

async function start({ fetchImpl, useMockData = false }) {
  const client = createCoinGeckoClient({
    baseUrl: 'https://api.coingecko.com/api/v3',
    apiKey: 'test-key',
    fetchImpl,
  });
  const cache = new TtlCache({ now: () => clock });
  const marketService = createMarketService({ client, cacheTtl: TTL, useMockData, cache, logger: quietLogger });
  const watchlistStore = createWatchlistStore(path.join(tmpDir, 'watchlist.json'));
  const app = createApp({ marketService, watchlistStore });
  await new Promise((resolve) => {
    server = app.listen(0, '127.0.0.1', resolve);
  });
  baseUrl = `http://127.0.0.1:${server.address().port}`;
}

async function api(method, url, body, { device = 'test-device-1' } = {}) {
  const headers = body ? { 'content-type': 'application/json' } : {};
  if (device) headers['x-device-id'] = device;
  const res = await fetch(baseUrl + url, {
    method,
    headers,
    body: body ? JSON.stringify(body) : undefined,
  });
  return { status: res.status, body: await res.json() };
}

beforeEach(() => {
  tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'coinscope-'));
  clock = Date.now();
});

afterEach(async () => {
  if (server) await new Promise((resolve) => server.close(resolve));
  server = null;
  fs.rmSync(tmpDir, { recursive: true, force: true });
});

test('health check responds', async () => {
  await start({ fetchImpl: failingFetch });
  const res = await api('GET', '/health');
  assert.equal(res.status, 200);
  assert.equal(res.body.status, 'ok');
});

test('markets are normalised, and the API key is sent as a header', async () => {
  let seenHeaders;
  const fetchImpl = fakeFetch([[/^\/coins\/markets$/, () => ({ body: [liveBitcoin] })]]);
  const wrapped = async (url, opts) => {
    seenHeaders = opts.headers;
    return fetchImpl(url, opts);
  };
  await start({ fetchImpl: wrapped });

  const res = await api('GET', '/api/coins');
  assert.equal(res.status, 200);
  assert.equal(res.body.meta.source, 'live');
  assert.deepEqual(
    {
      id: res.body.data[0].id,
      symbol: res.body.data[0].symbol,
      price: res.body.data[0].currentPrice,
      change: res.body.data[0].priceChangePercentage24h,
    },
    { id: 'bitcoin', symbol: 'BTC', price: 50000, change: 2.5 },
  );
  assert.equal(seenHeaders['x-cg-demo-api-key'], 'test-key');
});

test('second request within the TTL is served from cache (one upstream call)', async () => {
  const fetchImpl = fakeFetch([[/^\/coins\/markets$/, () => ({ body: [liveBitcoin] })]]);
  await start({ fetchImpl });

  await api('GET', '/api/coins');
  const second = await api('GET', '/api/coins');
  assert.equal(second.body.meta.source, 'cache');
  assert.equal(fetchImpl.calls.length, 1);
});

test('parallel requests share one upstream call', async () => {
  const fetchImpl = fakeFetch([[/^\/global$/, () => ({ body: { data: { active_cryptocurrencies: 5 } } })]]);
  await start({ fetchImpl });
  await Promise.all([api('GET', '/api/global'), api('GET', '/api/global'), api('GET', '/api/global')]);
  assert.equal(fetchImpl.calls.length, 1);
});

test('when CoinGecko fails after the cache expired, the stale copy is served', async () => {
  let down = false;
  const fetchImpl = fakeFetch([
    [/^\/coins\/markets$/, () => (down ? { status: 429 } : { body: [liveBitcoin] })],
  ]);
  await start({ fetchImpl });

  await api('GET', '/api/coins');
  down = true;
  clock += (TTL.markets + 1) * 1000; // let the cache expire

  const res = await api('GET', '/api/coins');
  assert.equal(res.status, 200);
  assert.equal(res.body.meta.source, 'stale');
  assert.equal(res.body.data[0].currentPrice, 50000);
});

test('when CoinGecko is unreachable and nothing is cached, sample data is served', async () => {
  await start({ fetchImpl: failingFetch });

  const markets = await api('GET', '/api/coins');
  assert.equal(markets.status, 200);
  assert.equal(markets.body.meta.source, 'mock');
  assert.ok(markets.body.data.length >= 10);

  const detail = await api('GET', '/api/coins/ethereum');
  assert.equal(detail.body.meta.source, 'mock');
  assert.equal(detail.body.data.symbol, 'ETH');

  const chart = await api('GET', '/api/coins/bitcoin/chart?days=7');
  assert.equal(chart.body.meta.source, 'mock');
  assert.ok(chart.body.data.length > 100);
  const last = chart.body.data[chart.body.data.length - 1];
  assert.equal(last.price, markets.body.data[0].currentPrice);

  const global = await api('GET', '/api/global');
  assert.equal(global.body.meta.source, 'mock');
  assert.ok(global.body.data.btcDominance > 0);
});

test('unknown coin: 404 from CoinGecko becomes a 404, not sample data', async () => {
  const fetchImpl = fakeFetch([[/^\/coins\/not-a-coin$/, () => ({ status: 404 })]]);
  await start({ fetchImpl });
  const res = await api('GET', '/api/coins/not-a-coin');
  assert.equal(res.status, 404);
  assert.match(res.body.error.message, /not found/);
});

test('unknown coin while offline returns 503', async () => {
  await start({ fetchImpl: failingFetch });
  const res = await api('GET', '/api/coins/not-a-coin');
  assert.equal(res.status, 503);
});

test('coin detail and chart are normalised', async () => {
  const fetchImpl = fakeFetch([
    [
      /^\/coins\/bitcoin$/,
      () => ({
        body: {
          id: 'bitcoin',
          symbol: 'btc',
          name: 'Bitcoin',
          image: { large: 'https://example.com/btc-large.png' },
          description: { en: '<a href="x">Bitcoin</a> is money.' },
          market_cap_rank: 1,
          market_data: {
            current_price: { usd: 50000 },
            market_cap: { usd: 1e12 },
            price_change_percentage_24h: -1.5,
            circulating_supply: 19e6,
            max_supply: 21e6,
          },
        },
      }),
    ],
    [/^\/coins\/bitcoin\/market_chart$/, () => ({ body: { prices: [[1, 10], [2, 11], [3, null]] } })],
  ]);
  await start({ fetchImpl });

  const detail = await api('GET', '/api/coins/bitcoin');
  assert.equal(detail.body.data.currentPrice, 50000);
  assert.equal(detail.body.data.description, 'Bitcoin is money.');
  assert.equal(detail.body.data.image, 'https://example.com/btc-large.png');
  assert.equal(detail.body.data.totalSupply, null);

  const chart = await api('GET', '/api/coins/bitcoin/chart?days=30');
  assert.deepEqual(chart.body.data, [
    { time: 1, price: 10 },
    { time: 2, price: 11 },
  ]);
  assert.equal(chart.body.meta.days, 30);
});

test('bad input is rejected with 400', async () => {
  await start({ fetchImpl: failingFetch });
  assert.equal((await api('GET', '/api/coins/bitcoin/chart?days=3')).status, 400);
  assert.equal((await api('GET', '/api/coins?page=0')).status, 400);
  assert.equal((await api('GET', '/api/coins/BAD$ID')).status, 400);
  assert.equal((await api('POST', '/api/watchlist', { id: '../etc' })).status, 400);
  assert.equal((await api('GET', '/api/nope')).status, 404);
});

test('watchlist: add, list with market data, ignore duplicates, remove, persist', async () => {
  await start({ fetchImpl: failingFetch }); // expand falls back to sample data

  assert.deepEqual((await api('GET', '/api/watchlist')).body.data.ids, []);

  const added = await api('POST', '/api/watchlist', { id: 'ethereum' });
  assert.equal(added.status, 201);
  await api('POST', '/api/watchlist', { id: 'bitcoin' });
  const dup = await api('POST', '/api/watchlist', { id: 'bitcoin' });
  assert.equal(dup.status, 200);
  assert.deepEqual(dup.body.data.ids, ['ethereum', 'bitcoin']);

  const expanded = await api('GET', '/api/watchlist?expand=1');
  assert.deepEqual(
    expanded.body.data.coins.map((c) => c.id),
    ['ethereum', 'bitcoin'],
  );

  const removed = await api('DELETE', '/api/watchlist/ethereum');
  assert.deepEqual(removed.body.data.ids, ['bitcoin']);
  assert.equal((await api('DELETE', '/api/watchlist/ethereum')).status, 200);

  const onDisk = JSON.parse(fs.readFileSync(path.join(tmpDir, 'watchlist.json'), 'utf8'));
  assert.deepEqual(onDisk.devices['test-device-1'], ['bitcoin']);
});

test('watchlist: each device has its own list, and the device id is required', async () => {
  await start({ fetchImpl: failingFetch });

  await api('POST', '/api/watchlist', { id: 'bitcoin' }, { device: 'phone-aaaa-1111' });
  await api('POST', '/api/watchlist', { id: 'ethereum' }, { device: 'phone-bbbb-2222' });

  const a = await api('GET', '/api/watchlist', undefined, { device: 'phone-aaaa-1111' });
  const b = await api('GET', '/api/watchlist', undefined, { device: 'phone-bbbb-2222' });
  assert.deepEqual(a.body.data.ids, ['bitcoin']);
  assert.deepEqual(b.body.data.ids, ['ethereum']);

  const missing = await api('GET', '/api/watchlist', undefined, { device: null });
  assert.equal(missing.status, 400);
  const bad = await api('GET', '/api/watchlist', undefined, { device: 'bad id!' });
  assert.equal(bad.status, 400);
});

test('root route describes the API', async () => {
  await start({ fetchImpl: failingFetch });
  const res = await api('GET', '/');
  assert.equal(res.status, 200);
  assert.equal(res.body.name, 'Coinscope API');
});

test('USE_MOCK_DATA mode never calls CoinGecko', async () => {
  const fetchImpl = fakeFetch([]);
  await start({ fetchImpl, useMockData: true });
  const res = await api('GET', '/api/coins');
  assert.equal(res.body.meta.source, 'mock');
  assert.equal(fetchImpl.calls.length, 0);
});
