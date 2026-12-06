import 'package:coinscope/core/view_status.dart';
import 'package:coinscope/data/api_client.dart';
import 'package:coinscope/data/coin_repository.dart';
import 'package:coinscope/data/models/coin.dart';
import 'package:coinscope/data/models/coin_detail.dart';
import 'package:coinscope/data/models/global_stats.dart';
import 'package:coinscope/data/models/price_point.dart';

Coin fakeCoin(
  String id, {
  String? name,
  double price = 1,
  double? change,
  double? marketCap,
  double? volume,
  int? rank,
}) {
  return Coin(
    id: id,
    symbol: id.substring(0, 3).toUpperCase(),
    name: name ?? id,
    currentPrice: price,
    priceChangePercentage24h: change,
    marketCap: marketCap,
    totalVolume: volume,
    marketCapRank: rank,
  );
}

final sampleCoins = [
  fakeCoin('bitcoin', name: 'Bitcoin', price: 97000, change: 1.8, marketCap: 1900e9, volume: 38e9, rank: 1),
  fakeCoin('ethereum', name: 'Ethereum', price: 3600, change: 2.7, marketCap: 435e9, volume: 19e9, rank: 2),
  fakeCoin('dogecoin', name: 'Dogecoin', price: 0.38, change: -3.2, marketCap: 56e9, volume: 3.9e9, rank: 8),
  fakeCoin('cardano', name: 'Cardano', price: 1.02, change: -2.4, marketCap: 35e9, volume: 1.2e9, rank: 9),
];

/// In-memory CoinRepository. Set the `fail...` flags to simulate errors.
class FakeCoinRepository implements CoinRepository {
  FakeCoinRepository({List<Coin>? coins, List<String>? watchlist})
    : coins = coins ?? sampleCoins,
      watchlistIds = watchlist ?? [];

  List<Coin> coins;
  List<String> watchlistIds;
  DataSource source = DataSource.live;

  bool failMarkets = false;
  bool failWatchlistWrite = false;
  int marketCalls = 0;

  static const _error = ApiException('Server is down');

  @override
  Future<Sourced<List<Coin>>> fetchMarkets({int page = 1, int perPage = 100}) async {
    marketCalls++;
    if (failMarkets) throw _error;
    return Sourced(coins, source);
  }

  @override
  Future<Sourced<CoinDetail>> fetchCoin(String id) async {
    final coin = coins.firstWhere((c) => c.id == id);
    return Sourced(
      CoinDetail(
        id: coin.id,
        symbol: coin.symbol,
        name: coin.name,
        currentPrice: coin.currentPrice,
        priceChangePercentage24h: coin.priceChangePercentage24h,
        marketCap: coin.marketCap,
      ),
      source,
    );
  }

  @override
  Future<Sourced<List<PricePoint>>> fetchChart(String id, ChartRange range) async {
    final now = DateTime(2026, 1, 1);
    return Sourced([
      for (var i = 0; i < 10; i++)
        PricePoint(time: now.add(Duration(hours: i)), price: 100.0 + i),
    ], source);
  }

  @override
  Future<Sourced<GlobalStats>> fetchGlobal() async {
    return Sourced(
      const GlobalStats(
        totalMarketCap: 3.41e12,
        totalVolume: 168e9,
        btcDominance: 56.4,
        ethDominance: 12.7,
        activeCryptocurrencies: 17284,
        markets: 1294,
        marketCapChangePercentage24h: 1.37,
      ),
      source,
    );
  }

  @override
  Future<Sourced<WatchlistData>> fetchWatchlist() async {
    return Sourced(
      WatchlistData(
        ids: List.of(watchlistIds),
        coins: coins.where((c) => watchlistIds.contains(c.id)).toList(),
      ),
      source,
    );
  }

  @override
  Future<List<String>> addToWatchlist(String id) async {
    if (failWatchlistWrite) throw _error;
    if (!watchlistIds.contains(id)) watchlistIds.add(id);
    return List.of(watchlistIds);
  }

  @override
  Future<List<String>> removeFromWatchlist(String id) async {
    if (failWatchlistWrite) throw _error;
    watchlistIds.remove(id);
    return List.of(watchlistIds);
  }
}
