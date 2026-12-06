const path = require('path');

require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

function intFromEnv(name, fallback) {
  const value = Number.parseInt(process.env[name], 10);
  return Number.isFinite(value) && value >= 0 ? value : fallback;
}

const config = {
  port: intFromEnv('PORT', 3000),
  coingecko: {
    apiKey: (process.env.COINGECKO_API_KEY || '').trim(),
    baseUrl: process.env.COINGECKO_BASE_URL || 'https://api.coingecko.com/api/v3',
    timeoutMs: intFromEnv('COINGECKO_TIMEOUT_MS', 8000),
  },
  useMockData: String(process.env.USE_MOCK_DATA).toLowerCase() === 'true',
  // Seconds. Markets change fast, charts and global stats much less so.
  cacheTtl: {
    markets: intFromEnv('CACHE_TTL_MARKETS', 60),
    detail: intFromEnv('CACHE_TTL_DETAIL', 120),
    chart: intFromEnv('CACHE_TTL_CHART', 300),
    global: intFromEnv('CACHE_TTL_GLOBAL', 120),
  },
  watchlistFile: path.resolve(
    path.join(__dirname, '..'),
    process.env.WATCHLIST_FILE || './data/watchlist.json',
  ),
};

module.exports = config;
