/// One row of the markets list (GET /api/coins).
class Coin {
  const Coin({
    required this.id,
    required this.symbol,
    required this.name,
    this.image,
    this.currentPrice,
    this.marketCap,
    this.marketCapRank,
    this.totalVolume,
    this.high24h,
    this.low24h,
    this.priceChangePercentage24h,
    this.circulatingSupply,
    this.totalSupply,
    this.maxSupply,
  });

  final String id;
  final String symbol;
  final String name;
  final String? image;
  final double? currentPrice;
  final double? marketCap;
  final int? marketCapRank;
  final double? totalVolume;
  final double? high24h;
  final double? low24h;
  final double? priceChangePercentage24h;
  final double? circulatingSupply;
  final double? totalSupply;
  final double? maxSupply;

  factory Coin.fromJson(Map<String, dynamic> json) {
    return Coin(
      id: json['id'] as String,
      symbol: (json['symbol'] as String? ?? '').toUpperCase(),
      name: json['name'] as String? ?? json['id'] as String,
      image: json['image'] as String?,
      currentPrice: toDoubleOrNull(json['currentPrice']),
      marketCap: toDoubleOrNull(json['marketCap']),
      marketCapRank: (json['marketCapRank'] as num?)?.toInt(),
      totalVolume: toDoubleOrNull(json['totalVolume']),
      high24h: toDoubleOrNull(json['high24h']),
      low24h: toDoubleOrNull(json['low24h']),
      priceChangePercentage24h: toDoubleOrNull(
        json['priceChangePercentage24h'],
      ),
      circulatingSupply: toDoubleOrNull(json['circulatingSupply']),
      totalSupply: toDoubleOrNull(json['totalSupply']),
      maxSupply: toDoubleOrNull(json['maxSupply']),
    );
  }
}

double? toDoubleOrNull(Object? value) => value is num ? value.toDouble() : null;
