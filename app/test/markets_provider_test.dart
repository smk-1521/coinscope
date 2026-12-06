import 'package:coinscope/core/view_status.dart';
import 'package:coinscope/state/markets_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeCoinRepository repository;
  late MarketsProvider provider;

  setUp(() {
    repository = FakeCoinRepository();
    provider = MarketsProvider(repository);
  });

  List<String> visibleIds() => provider.visibleCoins.map((c) => c.id).toList();

  test('load success: coins sorted by market cap, largest first', () async {
    await provider.load();
    expect(provider.status, ViewStatus.success);
    expect(visibleIds(), ['bitcoin', 'ethereum', 'dogecoin', 'cardano']);
  });

  test('load failure: error status with a message', () async {
    repository.failMarkets = true;
    await provider.load();
    expect(provider.status, ViewStatus.error);
    expect(provider.errorMessage, 'Server is down');
  });

  test('empty response: empty status', () async {
    repository.coins = [];
    await provider.load();
    expect(provider.status, ViewStatus.empty);
  });

  test('search matches name or symbol, case-insensitive', () async {
    await provider.load();
    provider.setQuery('ETH');
    expect(visibleIds(), ['ethereum']);
    provider.setQuery('  doge ');
    expect(visibleIds(), ['dogecoin']);
    provider.setQuery('zzz');
    expect(visibleIds(), isEmpty);
  });

  test('gainers and losers filters', () async {
    await provider.load();
    provider.setFilter(MarketFilter.gainers);
    expect(visibleIds(), ['bitcoin', 'ethereum']);
    provider.setFilter(MarketFilter.losers);
    expect(visibleIds(), ['dogecoin', 'cardano']);
  });

  test('sorting, and choosing the same sort again flips direction', () async {
    await provider.load();
    provider.setSort(MarketSort.change24h);
    expect(visibleIds(), ['ethereum', 'bitcoin', 'cardano', 'dogecoin']);
    provider.setSort(MarketSort.change24h);
    expect(visibleIds(), ['dogecoin', 'cardano', 'bitcoin', 'ethereum']);
    provider.setSort(MarketSort.name);
    expect(visibleIds(), ['bitcoin', 'cardano', 'dogecoin', 'ethereum']);
  });

  test('failed refresh keeps the existing list and returns the error', () async {
    await provider.load();
    repository.failMarkets = true;
    final error = await provider.refresh();
    expect(error, 'Server is down');
    expect(provider.status, ViewStatus.success);
    expect(provider.visibleCoins, hasLength(4));
  });
}
