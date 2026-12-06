import '../core/view_status.dart';
import '../data/coin_repository.dart';
import '../data/models/coin.dart';
import 'safe_notifier.dart';

/// State for the Watchlist tab and every star button in the app.
///
/// Starring is optimistic: the star changes immediately, the request runs in
/// the background, and if it fails the change is rolled back and an error is
/// returned for the screen to show.
class WatchlistProvider extends SafeChangeNotifier {
  WatchlistProvider(this._repository);

  final CoinRepository _repository;

  ViewStatus _status = ViewStatus.initial;
  String? _errorMessage;
  List<String> _ids = [];
  List<Coin> _coins = [];
  final Set<String> _pending = {};

  ViewStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Coin> get coins => List.unmodifiable(_coins);
  bool isWatched(String id) => _ids.contains(id);
  bool isPending(String id) => _pending.contains(id);

  Future<void> load() async {
    if (_status == ViewStatus.initial || _status == ViewStatus.error) {
      _status = ViewStatus.loading;
      notifyListeners();
    }
    _errorMessage = null;
    try {
      final result = await _repository.fetchWatchlist();
      _ids = List.of(result.data.ids);
      _coins = List.of(result.data.coins);
      _status = _ids.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } catch (error) {
      _errorMessage = messageFor(error);
      if (_coins.isEmpty) _status = ViewStatus.error;
    }
    notifyListeners();
  }

  /// Stars or un-stars [coin]. Returns null on success, or an error message.
  Future<String?> toggle(Coin coin) async {
    final id = coin.id;
    if (_pending.contains(id)) return null; // ignore double taps
    _pending.add(id);

    final wasWatched = isWatched(id);
    // Remember positions so a failed removal puts the coin back where it was.
    final idIndex = _ids.indexOf(id);
    final coinIndex = _coins.indexWhere((c) => c.id == id);
    final removedCoin = coinIndex >= 0 ? _coins[coinIndex] : coin;

    // 1. Update the UI straight away.
    if (wasWatched) {
      _ids.remove(id);
      _coins.removeWhere((c) => c.id == id);
    } else {
      _ids.add(id);
      _coins.add(coin);
    }
    _status = _ids.isEmpty ? ViewStatus.empty : ViewStatus.success;
    notifyListeners();

    // 2. Tell the server. 3. Roll back if it failed.
    try {
      if (wasWatched) {
        await _repository.removeFromWatchlist(id);
      } else {
        await _repository.addToWatchlist(id);
      }
      return null;
    } catch (error) {
      // Undo only this coin's change; other stars may have changed meanwhile.
      if (wasWatched) {
        if (!_ids.contains(id)) _ids.insert(_safeIndex(idIndex, _ids.length), id);
        if (!_coins.any((c) => c.id == id)) {
          _coins.insert(_safeIndex(coinIndex, _coins.length), removedCoin);
        }
      } else {
        _ids.remove(id);
        _coins.removeWhere((c) => c.id == id);
      }
      _status = _ids.isEmpty ? ViewStatus.empty : ViewStatus.success;
      return wasWatched
          ? 'Could not remove ${coin.name}: ${messageFor(error)}'
          : 'Could not add ${coin.name}: ${messageFor(error)}';
    } finally {
      _pending.remove(id);
      notifyListeners();
    }
  }

  /// [index] if it is still a valid insert position, otherwise the end.
  static int _safeIndex(int index, int length) =>
      index < 0 || index > length ? length : index;
}
