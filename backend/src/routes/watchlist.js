const express = require('express');
const { asyncHandler, HttpError } = require('../middleware/errors');
const { parseCoinId, parseDeviceId } = require('./validate');

/**
 * Every watchlist request carries an "X-Device-Id" header. The app creates
 * that id once per install, so each phone has its own watchlist.
 */
function watchlistRouter(store, marketService) {
  const router = express.Router();

  router.use((req, res, next) => {
    try {
      req.deviceId = parseDeviceId(req.get('x-device-id'));
      next();
    } catch (err) {
      next(err);
    }
  });

  // GET /api/watchlist           -> { data: { ids } }
  // GET /api/watchlist?expand=1  -> { data: { ids, coins: [market data] } }
  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const ids = await store.list(req.deviceId);
      if (!req.query.expand) return res.json({ data: { ids } });

      const result = await marketService.getMarketsByIds(ids);
      // Keep the order the user starred them in.
      const byId = new Map(result.data.map((c) => [c.id, c]));
      const coins = ids.map((id) => byId.get(id)).filter(Boolean);
      return res.json({ data: { ids, coins }, meta: result.meta });
    }),
  );

  // POST /api/watchlist  body: { "id": "bitcoin" }
  router.post(
    '/',
    asyncHandler(async (req, res) => {
      const coinId = parseCoinId(req.body && req.body.id);
      const { ids, added, full } = await store.add(req.deviceId, coinId);
      if (full) throw new HttpError(409, 'Watchlist is full');
      res.status(added ? 201 : 200).json({ data: { ids } });
    }),
  );

  // DELETE /api/watchlist/:id  (idempotent: removing a missing id is fine)
  router.delete(
    '/:id',
    asyncHandler(async (req, res) => {
      const { ids } = await store.remove(req.deviceId, parseCoinId(req.params.id));
      res.json({ data: { ids } });
    }),
  );

  return router;
}

module.exports = { watchlistRouter };
