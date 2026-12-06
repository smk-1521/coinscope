const config = require('./config');
const { createApp } = require('./app');
const { createCoinGeckoClient } = require('./services/coingeckoClient');
const { createMarketService } = require('./services/marketService');
const { createWatchlistStore } = require('./store/watchlistStore');

const client = createCoinGeckoClient(config.coingecko);
const marketService = createMarketService({
  client,
  cacheTtl: config.cacheTtl,
  useMockData: config.useMockData,
});
const watchlistStore = createWatchlistStore(config.watchlistFile);

const app = createApp({ marketService, watchlistStore });

// 0.0.0.0 so a phone or emulator on the same network can reach it.
app.listen(config.port, '0.0.0.0', () => {
  console.log(`Coinscope API listening on http://localhost:${config.port}`);
  if (config.useMockData) {
    console.log('USE_MOCK_DATA=true: serving bundled sample data only.');
  } else if (!config.coingecko.apiKey) {
    console.log('No COINGECKO_API_KEY set: using the keyless public API (lower rate limits).');
  }
});
