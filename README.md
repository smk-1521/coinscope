# Coinscope

A cryptocurrency market tracker: a **Flutter** app (Provider) backed by a small **Node.js / Express** API that sits between the app and [CoinGecko](https://www.coingecko.com/en/api).

**Live backend:** https://coinscope-api-l5g1.onrender.com (Render free tier; the first request after a quiet period can take up to a minute while the server wakes up).

| Markets | Coin detail | Stats | Watchlist |
|---|---|---|---|
| <img src="docs/screenshots/markets.jpg" width="200"> | <img src="docs/screenshots/detail.jpg" width="200"> | <img src="docs/screenshots/stats.jpg" width="200"> | <img src="docs/screenshots/watchlist.jpg" width="200"> |

**Download the app:** [latest APK from Releases](https://github.com/smk-1521/coinscope/releases/latest)

## Features

- **Markets**: top 100 coins with logo, price, 24h change and market cap
  - Search by name or symbol (debounced, 300 ms)
  - Filter chips: All / Gainers / Losers
  - Sort by market cap, price, 24h change, volume or name (tap again to reverse)
  - Pull to refresh
- **Coin detail**: price, 24h change, interactive chart (1D / 7D / 30D / 1Y, drag to see price and time), statistics grid (market cap, volume, 24h high/low, circulating / total / max supply, all-time high) and description
- **Stats**: total market cap and its 24h change, 24h volume, BTC/ETH dominance bar, number of active coins and exchanges
- **Watchlist**: star any coin from the list or the detail screen; saved on the backend, separately for each device
- Every screen has **loading**, **error with Retry**, and **empty** states
- A banner tells the user when they are seeing saved or sample data instead of live prices
- Light and dark theme

## Architecture

```
Flutter app                      Node.js backend                    CoinGecko
─────────────                    ─────────────────                  ─────────
Screen                           Express routes (validation)
  ↓ context.watch / read           ↓
Provider (ChangeNotifier)        MarketService ── TtlCache
  ↓                                ↓        └─ sample data (fallback)
CoinRepository  ── Dio ──HTTP──▶ CoinGecko client ──HTTPS + API key──▶ /api/v3
                                 WatchlistStore (JSON file)
```

### Why a backend instead of calling CoinGecko from the app?

1. **The API key stays secret.** A key inside an APK can be extracted. Here it lives only in the server's `.env`.
2. **Rate limits.** CoinGecko's free plan allows a limited number of calls per minute and per month. The backend caches each response (markets 60 s, detail 2 min, charts 5 min, global stats 2 min), so a hundred users refreshing at once still cost one CoinGecko call. Simultaneous requests for the same thing share a single upstream call.
3. **Resilience.** When CoinGecko fails (timeout, 429, outage), the backend answers in this order:
   1. fresh cache → `source: "cache"`
   2. CoinGecko → `source: "live"`
   3. the last good response, even if expired → `source: "stale"`
   4. bundled sample data → `source: "mock"`

   A real "coin not found" (404) is passed through as a 404 and is never hidden by sample data.
4. **A stable contract.** CoinGecko's large snake_case payloads are reduced to small camelCase objects. If CoinGecko changes a field, only `normalize.js` changes, not the app.

### Flutter: layers and state management

`Screen → Provider → CoinRepository → ApiClient (Dio) → backend`

- **Provider** was chosen because it is Flutter's officially recommended starting point, has little boilerplate, and is easy to follow: each screen watches one `ChangeNotifier`.
- `CoinRepository` is an abstract class. The real one calls the backend; tests use an in-memory fake, so providers and widgets are tested without a network.
- Each provider exposes a `ViewStatus` (`initial / loading / success / empty / error`), and screens switch on it. This is how every screen gets consistent loading, error and empty states.
- `SafeChangeNotifier` ignores updates after a screen is closed, so a late network response cannot crash the app.

### Notable decisions

- **Search, filter and sort run on the device.** The 100 coins arrive once; filtering them locally is instant and costs no API calls.
- **A watchlist per device, without a login.** On first launch the app creates a random id (stored with `shared_preferences`) and sends it as an `X-Device-Id` header. The backend keeps one list per id, so two people testing the app don't see each other's stars. The id identifies the install, not the person; real accounts would replace it.
- **Optimistic watchlist.** Tapping the star updates the UI immediately, then calls the server. If the call fails, only that coin's change is undone (back in the same position) and a SnackBar explains why. Double taps while a request is pending are ignored.
- **Pull-to-refresh keeps the old data on screen** if the refresh fails, and shows the error in a SnackBar instead of replacing the list with an error page.
- **The detail screen loads info and chart separately.** A slow or failed chart doesn't block the price and statistics, and the chart has its own Retry. Chart ranges already loaded are kept, so switching back is instant.
- **Tiny prices are readable.** `$0.00002410` instead of `$0.00`.

## Project structure

```
coinscope/
├── backend/
│   ├── src/
│   │   ├── server.js              # entry point
│   │   ├── app.js                 # Express app (dependencies injected, so it is testable)
│   │   ├── config.js              # reads .env
│   │   ├── routes/                # coins, watchlist, input validation
│   │   ├── services/
│   │   │   ├── coingeckoClient.js # the only file that knows CoinGecko URLs and the key
│   │   │   ├── marketService.js   # cache → live → stale → mock
│   │   │   ├── ttlCache.js        # TTL cache + shared in-flight requests
│   │   │   ├── normalize.js       # CoinGecko JSON → app JSON
│   │   │   └── mockData.js        # sample data and generated charts
│   │   ├── store/watchlistStore.js
│   │   ├── middleware/errors.js
│   │   └── data/mock/             # sample markets.json, global.json
│   └── test/api.test.js           # 14 tests (node:test)
├── app/
│   ├── lib/
│   │   ├── main.dart, app.dart    # providers wired here
│   │   ├── core/                  # config, theme, formatters, ViewStatus
│   │   ├── data/                  # ApiClient (Dio), CoinRepository, models/
│   │   ├── state/                 # Markets, CoinDetail, GlobalStats, Watchlist, Theme providers
│   │   ├── screens/               # home_shell, markets, coin_detail, stats, watchlist
│   │   └── widgets/               # coin tile, avatar, change badge, star, chart, state views
│   ├── test/                      # formatters, models, providers, widgets (with a fake repository)
│   └── tool/patch_platforms.dart  # adds Android/iOS network permissions after `flutter create`
├── render.yaml                    # one-click backend deploy on Render
└── .github/workflows/ci.yml       # runs backend tests, flutter analyze and flutter test
```

## Running it

### Requirements

- Node.js 20 or newer
- Flutter 3.29 or newer (`flutter --version`)
- Optional: a free CoinGecko **Demo** API key from the [developer dashboard](https://www.coingecko.com/en/developers/dashboard). Without a key, the keyless public API is used (lower limits), and sample data is served if that fails.

### 1. Backend

```bash
cd backend
cp .env.example .env        # Windows: copy .env.example .env
# put your key in .env: COINGECKO_API_KEY=...
npm install
npm start                   # http://localhost:3000
npm test                    # 14 tests
```

Set `USE_MOCK_DATA=true` in `.env` to run fully offline with sample data.

### 2. App

The repository holds the Dart code only; generate the Android/iOS folders once:

```bash
cd app
flutter create --org com.coinscope --project-name coinscope --platforms android,ios .
dart run tool/patch_platforms.dart   # INTERNET permission + allow http to the local backend
flutter pub get
flutter analyze
flutter test
flutter run
```

By default the app uses the **deployed backend** above, so it works on any network without running anything locally. To use a backend running on your own computer instead:

| Where the app runs | Command |
|---|---|
| Android emulator | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000` |
| iOS simulator | `flutter run --dart-define=API_BASE_URL=http://localhost:3000` |
| Real phone on the same Wi-Fi | `flutter run --dart-define=API_BASE_URL=http://<your-computer-ip>:3000` |

## API

All responses are `{ "data": ..., "meta": { "source": "live|cache|stale|mock", ... } }`; errors are `{ "error": { "message": "..." } }`.

| Method | Path | Description |
|---|---|---|
| GET | `/` | API name and list of endpoints |
| GET | `/health` | Health check |
| GET | `/api/coins?page=1&perPage=100` | Market list (perPage ≤ 250) |
| GET | `/api/coins/:id` | Coin detail |
| GET | `/api/coins/:id/chart?days=7` | Price history; `days` = 1, 7, 30, 90 or 365 |
| GET | `/api/global` | Global market stats |
| GET | `/api/watchlist?expand=1` | This device's starred ids (plus market data with `expand`) |
| POST | `/api/watchlist` | Body `{ "id": "bitcoin" }`; 201 if added, 200 if already there |
| DELETE | `/api/watchlist/:id` | Remove (idempotent) |

Watchlist requests need an `X-Device-Id` header (8–64 letters, digits, `-` or `_`); the app sends it automatically.

Inputs are validated: coin ids must look like CoinGecko ids (`a-z`, `0-9`, `-`), numbers must be in range, and bad requests get a 400.

## Deploying the backend (Render free tier)

1. Push this repo to GitHub.
2. In Render: **New → Blueprint** → choose the repo (it reads `render.yaml`).
3. Set `COINGECKO_API_KEY` in the service's environment.
4. Put the service's URL in `app/lib/core/config.dart` (`deployedBaseUrl`), then build the APK with `flutter build apk --release` and attach it to a GitHub Release.

Note: Render's free tier sleeps after inactivity (the first request takes a few seconds) and its disk is not permanent, so the file-based watchlist resets on redeploy.

## Testing

- **Backend** (`npm test`): normalisation, API key header, caching, shared in-flight requests, stale fallback, sample-data fallback, 404 vs 503, input validation, per-device watchlists and persistence. CoinGecko is replaced by a fake `fetch`, so tests run offline.
- **App** (`flutter test`): number formatting, JSON parsing, device id generation, markets search/filter/sort/refresh, watchlist optimistic update and rollback, and widget tests for the list, search, star button and error/Retry flow.

## What I'd improve with more time

- Pagination / infinite scroll beyond the top 100
- User accounts, with the watchlist in a database (SQLite or Postgres) instead of a JSON file (Render's free disk is temporary, so watchlists reset when the server redeploys)
- Offline cache on the device (e.g. Hive) so the app opens with the last prices
- Live price updates (WebSocket or periodic refresh while a screen is visible)
- Currency selector (USD / INR / EUR)
- Integration tests on a device, and golden tests for the chart
