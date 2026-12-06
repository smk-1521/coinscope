import 'coin.dart';

/// Full information for the detail screen (GET /api/coins/:id).
class CoinDetail {
  const CoinDetail({
    required this.id,
    required this.symbol,
    required this.name,
    this.image,
    this.description = '',
    this.homepage,
    this.marketCapRank,
    this.currentPrice,
    this.marketCap,
    this.totalVolume,
    this.high24h,
    this.low24h,
    this.priceChange24h,
    this.priceChangePercentage24h,
    this.circulatingSupply,
    this.totalSupply,
    this.maxSupply,
    this.ath,
    this.atl,
  });

  final String id;
  final String symbol;
  final String name;
  final String? image;
  final String description;
  final String? homepage;
  final int? marketCapRank;
  final double? currentPrice;
  final double? marketCap;
  final double? totalVolume;
  final double? high24h;
  final double? low24h;
  final double? priceChange24h;
  final double? priceChangePercentage24h;
  final double? circulatingSupply;
  final double? totalSupply;
  final double? maxSupply;
  final double? ath;
  final double? atl;

  /// The list-row version of this coin, used when starring from the
  /// detail screen.
  Coin toCoin() => Coin(
    id: id,
    symbol: symbol,
    name: name,
    image: image,
    currentPrice: currentPrice,
    marketCap: marketCap,
    marketCapRank: marketCapRank,
    totalVolume: totalVolume,
    high24h: high24h,
    low24h: low24h,
    priceChangePercentage24h: priceChangePercentage24h,
    circulatingSupply: circulatingSupply,
    totalSupply: totalSupply,
    maxSupply: maxSupply,
  );

  factory CoinDetail.fromJson(Map<String, dynamic> json) {
    return CoinDetail(
      id: json['id'] as String,
      symbol: (json['symbol'] as String? ?? '').toUpperCase(),
      name: json['name'] as String? ?? json['id'] as String,
      image: json['image'] as String?,
      description: json['description'] as String? ?? '',
      homepage: json['homepage'] as String?,
      marketCapRank: (json['marketCapRank'] as num?)?.toInt(),
      currentPrice: toDoubleOrNull(json['currentPrice']),
      marketCap: toDoubleOrNull(json['marketCap']),
      totalVolume: toDoubleOrNull(json['totalVolume']),
      high24h: toDoubleOrNull(json['high24h']),
      low24h: toDoubleOrNull(json['low24h']),
      priceChange24h: toDoubleOrNull(json['priceChange24h']),
      priceChangePercentage24h: toDoubleOrNull(
        json['priceChangePercentage24h'],
      ),
      circulatingSupply: toDoubleOrNull(json['circulatingSupply']),
      totalSupply: toDoubleOrNull(json['totalSupply']),
      maxSupply: toDoubleOrNull(json['maxSupply']),
      ath: toDoubleOrNull(json['ath']),
      atl: toDoubleOrNull(json['atl']),
    );
  }
}
