import '../core/view_status.dart';
import '../data/coin_repository.dart';
import '../data/models/global_stats.dart';
import 'safe_notifier.dart';

/// State for the Stats tab.
class GlobalStatsProvider extends SafeChangeNotifier {
  GlobalStatsProvider(this._repository);

  final CoinRepository _repository;

  ViewStatus _status = ViewStatus.initial;
  GlobalStats? _stats;
  String? _errorMessage;
  DataSource _source = DataSource.unknown;

  ViewStatus get status => _status;
  GlobalStats? get stats => _stats;
  String? get errorMessage => _errorMessage;
  DataSource get source => _source;

  Future<void> load() async {
    // Keep showing old numbers during a refresh.
    if (_stats == null) {
      _status = ViewStatus.loading;
      notifyListeners();
    }
    _errorMessage = null;
    try {
      final result = await _repository.fetchGlobal();
      _stats = result.data;
      _source = result.source;
      _status = ViewStatus.success;
    } catch (error) {
      _errorMessage = messageFor(error);
      if (_stats == null) _status = ViewStatus.error;
    }
    notifyListeners();
  }
}
