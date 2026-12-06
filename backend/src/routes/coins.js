const express = require('express');
const { asyncHandler, HttpError } = require('../middleware/errors');
const { parseCoinId, parsePositiveInt } = require('./validate');

// CoinGecko's free plan supports these ranges; 365 = 1 year.
const ALLOWED_DAYS = new Set([1, 7, 30, 90, 365]);

function coinsRouter(marketService) {
  const router = express.Router();

  // GET /api/coins?page=1&perPage=100
  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const page = parsePositiveInt(req.query.page, 1, { name: 'page', max: 50 });
      const perPage = parsePositiveInt(req.query.perPage, 100, { name: 'perPage', max: 250 });
      const result = await marketService.getMarkets({ page, perPage });
      res.json({ data: result.data, meta: { ...result.meta, page, perPage } });
    }),
  );

  // GET /api/coins/:id
  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const result = await marketService.getCoin(parseCoinId(req.params.id));
      res.json(result);
    }),
  );

  // GET /api/coins/:id/chart?days=7
  router.get(
    '/:id/chart',
    asyncHandler(async (req, res) => {
      const id = parseCoinId(req.params.id);
      const days = parsePositiveInt(req.query.days, 7, { name: 'days', max: 365 });
      if (!ALLOWED_DAYS.has(days)) {
        throw new HttpError(400, `days must be one of ${[...ALLOWED_DAYS].join(', ')}`);
      }
      const result = await marketService.getChart(id, days);
      res.json({ data: result.data, meta: { ...result.meta, days } });
    }),
  );

  return router;
}

module.exports = { coinsRouter };
