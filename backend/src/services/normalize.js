/**
 * Turns CoinGecko's payloads into the smaller, camelCase shapes the app uses.
 * If CoinGecko renames a field, only this file changes, not the Flutter app.
 */

const num = (value) => (typeof value === 'number' && Number.isFinite(value) ? value : null);

function normalizeMarketCoin(raw) {
  return {
    id: raw.id,
    symbol: String(raw.symbol || '').toUpperCase(),
    name: raw.name,
    image: raw.image || null,
    currentPrice: num(raw.current_price),
    marketCap: num(raw.market_cap),
    marketCapRank: num(raw.market_cap_rank),
    totalVolume: num(raw.total_volume),
    high24h: num(raw.high_24h),
    low24h: num(raw.low_24h),
    priceChange24h: num(raw.price_change_24h),
    priceChangePercentage24h: num(raw.price_change_percentage_24h),
    circulatingSupply: num(raw.circulating_supply),
    totalSupply: num(raw.total_supply),
    maxSupply: num(raw.max_supply),
    lastUpdated: raw.last_updated || null,
  };
}

function stripHtml(text) {
  return String(text || '')
    .replace(/<[^>]*>/g, '')
    .replace(/\r\n/g, '\n')
    .trim();
}

function normalizeCoinDetail(raw) {
  const md = raw.market_data || {};
  const usd = (field) => num(md[field] && md[field].usd);
  return {
    id: raw.id,
    symbol: String(raw.symbol || '').toUpperCase(),
    name: raw.name,
    image: (raw.image && (raw.image.large || raw.image.small)) || null,
    description: stripHtml(raw.description && raw.description.en),
    homepage: (raw.links && raw.links.homepage && raw.links.homepage.find(Boolean)) || null,
    marketCapRank: num(raw.market_cap_rank),
    currentPrice: usd('current_price'),
    marketCap: usd('market_cap'),
    totalVolume: usd('total_volume'),
    high24h: usd('high_24h'),
    low24h: usd('low_24h'),
    priceChange24h: num(md.price_change_24h),
    priceChangePercentage24h: num(md.price_change_percentage_24h),
    circulatingSupply: num(md.circulating_supply),
    totalSupply: num(md.total_supply),
    maxSupply: num(md.max_supply),
    ath: usd('ath'),
    athDate: (md.ath_date && md.ath_date.usd) || null,
    atl: usd('atl'),
    atlDate: (md.atl_date && md.atl_date.usd) || null,
    lastUpdated: raw.last_updated || null,
  };
}

function normalizeChart(raw) {
  const prices = Array.isArray(raw.prices) ? raw.prices : [];
  return prices
    .filter((pair) => Array.isArray(pair) && num(pair[0]) !== null && num(pair[1]) !== null)
    .map(([time, price]) => ({ time, price }));
}

function normalizeGlobal(raw) {
  const d = raw.data || {};
  const pct = d.market_cap_percentage || {};
  return {
    totalMarketCap: num(d.total_market_cap && d.total_market_cap.usd),
    totalVolume: num(d.total_volume && d.total_volume.usd),
    btcDominance: num(pct.btc),
    ethDominance: num(pct.eth),
    activeCryptocurrencies: num(d.active_cryptocurrencies),
    markets: num(d.markets),
    marketCapChangePercentage24h: num(d.market_cap_change_percentage_24h_usd),
    updatedAt: num(d.updated_at) !== null ? new Date(d.updated_at * 1000).toISOString() : null,
  };
}

module.exports = { normalizeMarketCoin, normalizeCoinDetail, normalizeChart, normalizeGlobal };
