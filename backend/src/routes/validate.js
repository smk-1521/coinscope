const { HttpError } = require('../middleware/errors');

// CoinGecko ids look like "bitcoin", "avalanche-2", "usd-coin".
const COIN_ID = /^[a-z0-9][a-z0-9-]{0,99}$/;

function parseCoinId(value) {
  const id = String(value || '').trim().toLowerCase();
  if (!COIN_ID.test(id)) throw new HttpError(400, 'Invalid coin id');
  return id;
}

// Random id the app generates once per install, e.g. a 32-character hex string.
const DEVICE_ID = /^[A-Za-z0-9_-]{8,64}$/;

function parseDeviceId(value) {
  const id = String(value || '').trim();
  if (!DEVICE_ID.test(id)) throw new HttpError(400, 'Missing or invalid X-Device-Id header');
  return id;
}

function parsePositiveInt(value, fallback, { name, max }) {
  if (value === undefined || value === '') return fallback;
  const n = Number(value);
  if (!Number.isInteger(n) || n < 1 || n > max) {
    throw new HttpError(400, `${name} must be a whole number between 1 and ${max}`);
  }
  return n;
}

module.exports = { parseCoinId, parseDeviceId, parsePositiveInt };
