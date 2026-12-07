const express = require('express');
const cors = require('cors');
const { coinsRouter } = require('./routes/coins');
const { watchlistRouter } = require('./routes/watchlist');
const { asyncHandler, notFoundHandler, errorHandler } = require('./middleware/errors');

/**
 * Builds the Express app. Dependencies are passed in so tests can use a
 * fake CoinGecko client and a temporary watchlist file.
 */
function createApp({ marketService, watchlistStore }) {
  const app = express();
  app.disable('x-powered-by');
  app.use(cors());
  app.use(express.json({ limit: '10kb' }));

  app.get('/', (req, res) =>
    res.json({
      name: 'Coinscope API',
      status: 'ok',
      endpoints: [
        'GET /health',
        'GET /api/coins?page=1&perPage=100',
        'GET /api/coins/:id',
        'GET /api/coins/:id/chart?days=7',
        'GET /api/global',
        'GET|POST /api/watchlist (header X-Device-Id)',
        'DELETE /api/watchlist/:id (header X-Device-Id)',
      ],
    }),
  );
  app.get('/health', (req, res) => res.json({ status: 'ok' }));

  app.use('/api/coins', coinsRouter(marketService));
  app.use('/api/watchlist', watchlistRouter(watchlistStore, marketService));

  app.get(
    '/api/global',
    asyncHandler(async (req, res) => {
      res.json(await marketService.getGlobal());
    }),
  );

  app.use(notFoundHandler);
  app.use(errorHandler);
  return app;
}

module.exports = { createApp };
