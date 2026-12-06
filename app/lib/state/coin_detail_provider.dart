import '../core/view_status.dart';
import '../data/coin_repository.dart';
import '../data/models/coin_detail.dart';
import '../data/models/price_point.dart';
import 'safe_notifier.dart';

/// State for one coin's detail screen. The coin info and the chart load
/// independently, so a slow or failed chart doesn't block the rest.
class CoinDetailProvider extends SafeChangeNotifier {
  CoinDetailProvider(this._repository, this.coinId);

  final CoinRepository _repository;
  final String coinId;

  ViewStatus _detailStatus = ViewStatus.initial;
  CoinDetail? _detail;
  String? _detailError;
  DataSource _source = DataSource.unknown;

  ViewStatus _chartStatus = ViewStatus.initial;
  ChartRange _range = ChartRange.week;
  List<PricePoint> _points = const [];
  String? _chartError;

  /// Charts already loaded on this screen, so switching back to a range is instant.
  final Map<ChartRange, List<PricePoint>> _chartCache = {};

  ViewStatus get detailStatus => _detailStatus;
  CoinDetail? get detail => _detail;
  String? get detailError => _detailError;
  DataSource get source => _source;

  ViewStatus get chartStatus => _chartStatus;
  ChartRange get range => _range;
  List<PricePoint> get points => _points;
  String? get chartError => _chartError;

  Future<void> load() => Future.wait([loadDetail(), _loadChart(_range)]);

  Future<void> loadDetail() async {
    _detailStatus = ViewStatus.loading;
    _detailError = null;
    notifyListeners();
    try {
      final result = await _repository.fetchCoin(coinId);
      _detail = result.data;
      _source = result.source;
      _detailStatus = ViewStatus.success;
    } catch (error) {
      _detailStatus = ViewStatus.error;
      _detailError = messageFor(error);
    }
    notifyListeners();
  }

  Future<void> selectRange(ChartRange range) async {
    if (range == _range && _chartStatus == ViewStatus.success) return;
    _range = range;
    await _loadChart(range);
  }

  Future<void> retryChart() {
    _chartCache.remove(_range);
    return _loadChart(_range);
  }

  Future<void> _loadChart(ChartRange range) async {
    final cached = _chartCache[range];
    if (cached != null) {
      _points = cached;
      _chartStatus = ViewStatus.success;
      _chartError = null;
      notifyListeners();
      return;
    }

    _chartStatus = ViewStatus.loading;
    _chartError = null;
    notifyListeners();
    try {
      final result = await _repository.fetchChart(coinId, range);
      _chartCache[range] = result.data;
      // The user may have tapped another range while this one was loading.
      if (range != _range) return;
      _points = result.data;
      _chartStatus = result.data.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } catch (error) {
      if (range != _range) return;
      _chartStatus = ViewStatus.error;
      _chartError = messageFor(error);
    }
    notifyListeners();
  }
}
