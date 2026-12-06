import '../core/view_status.dart';
import 'api_client.dart';
import 'models/coin.dart';
import 'models/coin_detail.dart';
import 'models/global_stats.dart';
import 'models/price_point.dart';

/// Data plus where the backend got it from (live, cache, stale, mock).
class Sourced<T> {
  const Sourced(this.data, this.source);

  final T data;
  final DataSource source;
}

/// The starred coin ids, plus market data for each of them.
class WatchlistData {
  const WatchlistData({required this.ids, required this.coins});

  final List<String> ids;
  final List<Coin> coins;
}

/// What the providers depend on. Tests pass a fake implementation.
abstract class CoinRepository {
  Future<Sourced<List<Coin>>> fetchMarkets({int page = 1, int perPage = 100});
  Future<Sourced<CoinDetail>> fetchCoin(String id);
  Future<Sourced<List<PricePoint>>> fetchChart(String id, ChartRange range);
  Future<Sourced<GlobalStats>> fetchGlobal();
  Future<Sourced<WatchlistData>> fetchWatchlist();
  Future<List<String>> addToWatchlist(String id);
  Future<List<String>> removeFromWatchlist(String id);
}

/// Talks to the Coinscope backend and turns JSON into models.
class ApiCoinRepository implements CoinRepository {
  ApiCoinRepository(this._client);

  final ApiClient _client;

  @override
  Future<Sourced<List<Coin>>> fetchMarkets({
    int page = 1,
    int perPage = 100,
  }) async {
    final body = await _client.get(
      '/api/coins',
      query: {'page': page, 'perPage': perPage},
    );
    return Sourced(_coinList(body['data']), _source(body));
  }

  @override
  Future<Sourced<CoinDetail>> fetchCoin(String id) async {
    final body = await _client.get('/api/coins/$id');
    return Sourced(
      CoinDetail.fromJson(body['data'] as Map<String, dynamic>),
      _source(body),
    );
  }

  @override
  Future<Sourced<List<PricePoint>>> fetchChart(
    String id,
    ChartRange range,
  ) async {
    final body = await _client.get(
      '/api/coins/$id/chart',
      query: {'days': range.days},
    );
    final points =
        (body['data'] as List<dynamic>? ?? const [])
            .map((e) => PricePoint.fromJson(e as Map<String, dynamic>))
            .toList();
    return Sourced(points, _source(body));
  }

  @override
  Future<Sourced<GlobalStats>> fetchGlobal() async {
    final body = await _client.get('/api/global');
    return Sourced(
      GlobalStats.fromJson(body['data'] as Map<String, dynamic>),
      _source(body),
    );
  }

  @override
  Future<Sourced<WatchlistData>> fetchWatchlist() async {
    final body = await _client.get('/api/watchlist', query: {'expand': 1});
    final data = body['data'] as Map<String, dynamic>;
    return Sourced(
      WatchlistData(
        ids: (data['ids'] as List<dynamic>? ?? const []).cast<String>(),
        coins: _coinList(data['coins']),
      ),
      _source(body),
    );
  }

  @override
  Future<List<String>> addToWatchlist(String id) async {
    final body = await _client.post('/api/watchlist', data: {'id': id});
    return _ids(body);
  }

  @override
  Future<List<String>> removeFromWatchlist(String id) async {
    final body = await _client.delete('/api/watchlist/$id');
    return _ids(body);
  }

  List<Coin> _coinList(Object? json) => (json as List<dynamic>? ?? const [])
      .map((e) => Coin.fromJson(e as Map<String, dynamic>))
      .toList();

  List<String> _ids(Map<String, dynamic> body) {
    final data = body['data'] as Map<String, dynamic>;
    return (data['ids'] as List<dynamic>).cast<String>().toList();
  }

  DataSource _source(Map<String, dynamic> body) {
    final meta = body['meta'];
    return dataSourceFromString(meta is Map ? meta['source'] as String? : null);
  }
}
