/// One point of a price chart (GET /api/coins/:id/chart).
class PricePoint {
  const PricePoint({required this.time, required this.price});

  final DateTime time;
  final double price;

  factory PricePoint.fromJson(Map<String, dynamic> json) {
    return PricePoint(
      time: DateTime.fromMillisecondsSinceEpoch((json['time'] as num).toInt()),
      price: (json['price'] as num).toDouble(),
    );
  }
}

/// The time ranges offered on the detail screen.
enum ChartRange {
  day('1D', 1),
  week('7D', 7),
  month('30D', 30),
  year('1Y', 365);

  const ChartRange(this.label, this.days);

  final String label;
  final int days;
}
