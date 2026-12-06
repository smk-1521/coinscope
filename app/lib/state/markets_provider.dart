import '../core/view_status.dart';
import '../data/coin_repository.dart';
import '../data/models/coin.dart';
import 'safe_notifier.dart';

enum MarketFilter {
  all('All'),
  gainers('Gainers'),
  losers('Losers');

  const MarketFilter(this.label);
  final String label;
}

enum MarketSort {
  marketCap('Market cap'),
  price('Price'),
  change24h('24h change'),
  volume('Volume'),
  name('Name');

  const MarketSort(this.label);
  final String label;
}

/// State for the Markets tab.
///
/// The backend returns the top 100 coins once; search, filter and sort then
/// run on the device. That keeps typing instant and saves API calls, which
/// matters with CoinGecko's free-plan rate limit.
class MarketsProvider extends SafeChangeNotifier {
  MarketsProvider(this._repository);

  final CoinRepository _repository;

  ViewStatus _status = ViewStatus.initial;
  String? _errorMessage;
  List<Coin> _allCoins = const [];
  DataSource _source = DataSource.unknown;

  String _query = '';
  MarketFilter _filter = MarketFilter.all;
  MarketSort _sort = MarketSort.marketCap;
  bool _descending = true;

  List<Coin>? _visibleCache;

  ViewStatus get status => _status;
  String? get errorMessage => _errorMessage;
  DataSource get source => _source;
  String get query => _query;
  MarketFilter get filter => _filter;
  MarketSort get sort => _sort;
  bool get descending => _descending;
  bool get hasData => _allCoins.isNotEmpty;

  /// Coins after search, filter and sort.
  List<Coin> get visibleCoins => _visibleCache ??= _computeVisible();

  /// First load (shows the full-screen spinner).
  Future<void> load() async {
    if (_status == ViewStatus.loading) return;
    _status = ViewStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchMarkets();
      _setCoins(result);
    } catch (error) {
      _status = ViewStatus.error;
      _errorMessage = messageFor(error);
    }
    notifyListeners();
  }

  /// Pull-to-refresh: keeps the current list on screen while loading.
  /// Returns an error message if it failed, so the screen can show a SnackBar.
  Future<String?> refresh() async {
    if (!hasData) {
      await load();
      return _status == ViewStatus.error ? _errorMessage : null;
    }
    try {
      final result = await _repository.fetchMarkets();
      _setCoins(result);
      notifyListeners();
      return null;
    } catch (error) {
      return messageFor(error);
    }
  }

  void setQuery(String value) {
    final trimmed = value.trim();
    if (trimmed == _query) return;
    _query = trimmed;
    _invalidate();
  }

  void setFilter(MarketFilter value) {
    if (value == _filter) return;
    _filter = value;
    _invalidate();
  }

  /// Choosing the active sort again flips the direction.
  void setSort(MarketSort value) {
    if (value == _sort) {
      _descending = !_descending;
    } else {
      _sort = value;
      _descending = value != MarketSort.name; // A–Z by default for names
    }
    _invalidate();
  }

  void _setCoins(Sourced<List<Coin>> result) {
    _allCoins = result.data;
    _source = result.source;
    _status = _allCoins.isEmpty ? ViewStatus.empty : ViewStatus.success;
    _errorMessage = null;
    _visibleCache = null;
  }

  void _invalidate() {
    _visibleCache = null;
    notifyListeners();
  }

  List<Coin> _computeVisible() {
    final q = _query.toLowerCase();
    final result = _allCoins.where((coin) {
      if (q.isNotEmpty &&
          !coin.name.toLowerCase().contains(q) &&
          !coin.symbol.toLowerCase().contains(q)) {
        return false;
      }
      final change = coin.priceChangePercentage24h;
      return switch (_filter) {
        MarketFilter.all => true,
        MarketFilter.gainers => change != null && change > 0,
        MarketFilter.losers => change != null && change < 0,
      };
    }).toList();

    result.sort((a, b) {
      final compared = switch (_sort) {
        MarketSort.marketCap => _compareNullable(a.marketCap, b.marketCap),
        MarketSort.price => _compareNullable(a.currentPrice, b.currentPrice),
        MarketSort.change24h => _compareNullable(
          a.priceChangePercentage24h,
          b.priceChangePercentage24h,
        ),
        MarketSort.volume => _compareNullable(a.totalVolume, b.totalVolume),
        MarketSort.name => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
      };
      return _descending ? -compared : compared;
    });
    return List.unmodifiable(result);
  }

  /// Missing values always sort as the smallest.
  static int _compareNullable(double? a, double? b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    return a.compareTo(b);
  }
}
