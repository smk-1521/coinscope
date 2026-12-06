import 'package:coinscope/core/view_status.dart';
import 'package:coinscope/state/watchlist_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  test('starts empty, then add and remove', () async {
    final repository = FakeCoinRepository();
    final provider = WatchlistProvider(repository);
    await provider.load();
    expect(provider.status, ViewStatus.empty);

    final bitcoin = sampleCoins.first;
    expect(await provider.toggle(bitcoin), isNull);
    expect(provider.isWatched('bitcoin'), isTrue);
    expect(repository.watchlistIds, ['bitcoin']);
    expect(provider.status, ViewStatus.success);

    expect(await provider.toggle(bitcoin), isNull);
    expect(provider.isWatched('bitcoin'), isFalse);
    expect(repository.watchlistIds, isEmpty);
    expect(provider.status, ViewStatus.empty);
  });

  test('optimistic: the star changes before the server answers', () async {
    final provider = WatchlistProvider(FakeCoinRepository());
    await provider.load();

    final pending = provider.toggle(sampleCoins.first);
    expect(provider.isWatched('bitcoin'), isTrue); // already updated
    await pending;
    expect(provider.isWatched('bitcoin'), isTrue);
  });

  test('failed add is rolled back and returns an error', () async {
    final repository = FakeCoinRepository()..failWatchlistWrite = true;
    final provider = WatchlistProvider(repository);
    await provider.load();

    final error = await provider.toggle(sampleCoins.first);
    expect(error, contains('Could not add Bitcoin'));
    expect(provider.isWatched('bitcoin'), isFalse);
    expect(provider.coins, isEmpty);
  });

  test('failed remove puts the coin back in the same position', () async {
    final repository = FakeCoinRepository(
      watchlist: ['bitcoin', 'ethereum', 'dogecoin'],
    );
    final provider = WatchlistProvider(repository);
    await provider.load();
    repository.failWatchlistWrite = true;

    final error = await provider.toggle(sampleCoins[1]); // ethereum
    expect(error, contains('Could not remove Ethereum'));
    expect(provider.coins.map((c) => c.id), ['bitcoin', 'ethereum', 'dogecoin']);
  });
}
