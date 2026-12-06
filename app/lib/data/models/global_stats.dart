import 'coin.dart';

/// Whole-market numbers for the Stats screen (GET /api/global).
class GlobalStats {
  const GlobalStats({
    this.totalMarketCap,
    this.totalVolume,
    this.btcDominance,
    this.ethDominance,
    this.activeCryptocurrencies,
    this.markets,
    this.marketCapChangePercentage24h,
  });

  final double? totalMarketCap;
  final double? totalVolume;
  final double? btcDominance;
  final double? ethDominance;
  final int? activeCryptocurrencies;
  final int? markets;
  final double? marketCapChangePercentage24h;

  factory GlobalStats.fromJson(Map<String, dynamic> json) {
    return GlobalStats(
      totalMarketCap: toDoubleOrNull(json['totalMarketCap']),
      totalVolume: toDoubleOrNull(json['totalVolume']),
      btcDominance: toDoubleOrNull(json['btcDominance']),
      ethDominance: toDoubleOrNull(json['ethDominance']),
      activeCryptocurrencies: (json['activeCryptocurrencies'] as num?)?.toInt(),
      markets: (json['markets'] as num?)?.toInt(),
      marketCapChangePercentage24h: toDoubleOrNull(
        json['marketCapChangePercentage24h'],
      ),
    );
  }
}
