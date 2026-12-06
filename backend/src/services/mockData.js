/**
 * Sample data served when CoinGecko is unreachable or USE_MOCK_DATA=true.
 * Values are illustrative, not live prices.
 */
const rawMarkets = require('../data/mock/markets.json');
const rawGlobal = require('../data/mock/global.json');
const { normalizeMarketCoin, normalizeGlobal } = require('./normalize');

const DESCRIPTIONS = {
  bitcoin: 'Bitcoin is the first decentralized cryptocurrency, launched in 2009.',
  ethereum: 'Ethereum is a programmable blockchain for smart contracts and decentralized apps.',
};

const markets = rawMarkets.map(normalizeMarketCoin);

function getMarkets({ page = 1, perPage = 100, ids } = {}) {
  const list = ids && ids.length ? markets.filter((c) => ids.includes(c.id)) : markets;
  const start = (page - 1) * perPage;
  return list.slice(start, start + perPage);
}

function getCoinDetail(id) {
  const coin = markets.find((c) => c.id === id);
  if (!coin) return null;
  return {
    id: coin.id,
    symbol: coin.symbol,
    name: coin.name,
    image: coin.image,
    description: DESCRIPTIONS[id] || `${coin.name} (${coin.symbol}) sample data.`,
    homepage: null,
    marketCapRank: coin.marketCapRank,
    currentPrice: coin.currentPrice,
    marketCap: coin.marketCap,
    totalVolume: coin.totalVolume,
    high24h: coin.high24h,
    low24h: coin.low24h,
    priceChange24h: coin.priceChange24h,
    priceChangePercentage24h: coin.priceChangePercentage24h,
    circulatingSupply: coin.circulatingSupply,
    totalSupply: coin.totalSupply,
    maxSupply: coin.maxSupply,
    ath: coin.currentPrice ? +(coin.currentPrice * 1.35).toPrecision(6) : null,
    athDate: null,
    atl: coin.currentPrice ? +(coin.currentPrice * 0.02).toPrecision(6) : null,
    atlDate: null,
    lastUpdated: coin.lastUpdated,
  };
}

/** Deterministic pseudo-random numbers so the sample chart looks the same every time. */
function seededRandom(seedText) {
  let seed = 0;
  for (const ch of seedText) seed = (seed * 31 + ch.charCodeAt(0)) >>> 0;
  return () => {
    seed = (seed * 1664525 + 1013904223) >>> 0;
    return seed / 2 ** 32;
  };
}

/** A random walk that ends at the coin's current price. */
function getChart(id, days, now = Date.now()) {
  const coin = markets.find((c) => c.id === id);
  if (!coin || !coin.currentPrice) return null;

  const points = days <= 1 ? 288 : days <= 30 ? days * 24 : days; // 5-min, hourly, daily
  const stepMs = (days * 24 * 60 * 60 * 1000) / points;
  const random = seededRandom(`${id}:${days}`);
  const volatility = days <= 1 ? 0.002 : days <= 30 ? 0.006 : 0.03;

  const series = new Array(points + 1);
  let price = coin.currentPrice;
  for (let i = points; i >= 0; i -= 1) {
    series[i] = { time: Math.round(now - (points - i) * stepMs), price: +price.toPrecision(8) };
    price *= 1 + (random() - 0.5) * 2 * volatility;
  }
  return series;
}

function getGlobal() {
  return normalizeGlobal(rawGlobal);
}

module.exports = { getMarkets, getCoinDetail, getChart, getGlobal };
