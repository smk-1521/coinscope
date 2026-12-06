import 'package:coinscope/data/models/coin.dart';
import 'package:coinscope/data/models/coin_detail.dart';
import 'package:coinscope/data/models/global_stats.dart';
import 'package:coinscope/data/models/price_point.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Coin.fromJson reads the backend shape and tolerates nulls/ints', () {
    final coin = Coin.fromJson({
      'id': 'bitcoin',
      'symbol': 'btc',
      'name': 'Bitcoin',
      'image': null,
      'currentPrice': 97250, // int in JSON
      'marketCapRank': 1,
      'priceChangePercentage24h': -1.5,
      'maxSupply': null,
    });

    expect(coin.symbol, 'BTC');
    expect(coin.currentPrice, 97250.0);
    expect(coin.marketCapRank, 1);
    expect(coin.priceChangePercentage24h, -1.5);
    expect(coin.maxSupply, isNull);
    expect(coin.image, isNull);
  });

  test('CoinDetail.fromJson and toCoin', () {
    final detail = CoinDetail.fromJson({
      'id': 'ethereum',
      'symbol': 'ETH',
      'name': 'Ethereum',
      'description': 'Smart contracts.',
      'currentPrice': 3612.45,
      'marketCap': 435100000000,
    });

    expect(detail.description, 'Smart contracts.');
    expect(detail.toCoin().id, 'ethereum');
    expect(detail.toCoin().marketCap, 435100000000.0);
  });

  test('PricePoint.fromJson converts epoch milliseconds', () {
    final point = PricePoint.fromJson({'time': 1764590400000, 'price': 10});
    expect(point.time.millisecondsSinceEpoch, 1764590400000);
    expect(point.price, 10.0);
  });

  test('GlobalStats.fromJson', () {
    final stats = GlobalStats.fromJson({
      'totalMarketCap': 3.41e12,
      'btcDominance': 56.45,
      'activeCryptocurrencies': 17284,
    });
    expect(stats.totalMarketCap, 3.41e12);
    expect(stats.btcDominance, 56.45);
    expect(stats.activeCryptocurrencies, 17284);
    expect(stats.totalVolume, isNull);
  });
}
