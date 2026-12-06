/**
 * Thin wrapper around the CoinGecko REST API.
 * Only this file knows CoinGecko's URLs and the API key.
 */

class UpstreamError extends Error {
  constructor(message, status) {
    super(message);
    this.name = 'UpstreamError';
    // HTTP status from CoinGecko, or null for network errors / timeouts.
    this.status = status ?? null;
  }
}

function createCoinGeckoClient({ baseUrl, apiKey, timeoutMs = 8000, fetchImpl = globalThis.fetch }) {
  async function get(path, query = {}) {
    const url = new URL(baseUrl.replace(/\/$/, '') + path);
    for (const [key, value] of Object.entries(query)) {
      if (value !== undefined && value !== null && value !== '') {
        url.searchParams.set(key, String(value));
      }
    }

    const headers = { accept: 'application/json' };
    // Demo-plan keys go in this header. The key never leaves the server.
    if (apiKey) headers['x-cg-demo-api-key'] = apiKey;

    let response;
    try {
      response = await fetchImpl(url, { headers, signal: AbortSignal.timeout(timeoutMs) });
    } catch (err) {
      throw new UpstreamError(`CoinGecko unreachable: ${err.message}`, null);
    }

    if (!response.ok) {
      throw new UpstreamError(`CoinGecko responded ${response.status}`, response.status);
    }
    return response.json();
  }

  return {
    markets: ({ page = 1, perPage = 100, ids } = {}) =>
      get('/coins/markets', {
        vs_currency: 'usd',
        order: 'market_cap_desc',
        per_page: perPage,
        page,
        ids: ids && ids.length ? ids.join(',') : undefined,
        price_change_percentage: '24h',
      }),

    coin: (id) =>
      get(`/coins/${encodeURIComponent(id)}`, {
        localization: false,
        tickers: false,
        market_data: true,
        community_data: false,
        developer_data: false,
        sparkline: false,
      }),

    marketChart: (id, days) =>
      get(`/coins/${encodeURIComponent(id)}/market_chart`, { vs_currency: 'usd', days }),

    global: () => get('/global'),
  };
}

module.exports = { createCoinGeckoClient, UpstreamError };
