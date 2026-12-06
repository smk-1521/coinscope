const express = require('express');
const { asyncHandler } = require('../middleware/errors');
const { parseCoinId } = require('./validate');

function watchlistRouter(store, marketService) {
  const router = express.Router();

  // GET /api/watchlist           -> { data: { ids } }
  // GET /api/watchlist?expand=1  -> { data: { ids, coins: [market data] } }
  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const ids = await store.list();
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
      const id = parseCoinId(req.body && req.body.id);
      const { ids, added } = await store.add(id);
      res.status(added ? 201 : 200).json({ data: { ids } });
    }),
  );

  // DELETE /api/watchlist/:id  (idempotent: removing a missing id is fine)
  router.delete(
    '/:id',
    asyncHandler(async (req, res) => {
      const { ids } = await store.remove(parseCoinId(req.params.id));
      res.json({ data: { ids } });
    }),
  );

  return router;
}

module.exports = { watchlistRouter };
