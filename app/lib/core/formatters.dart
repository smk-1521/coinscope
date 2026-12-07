import 'package:intl/intl.dart';

/// Number formatting used across the app, kept in one place so every screen
/// shows numbers the same way.
class Formatters {
  Formatters._();

  static final NumberFormat _grouped = NumberFormat.decimalPattern('en_US');

  /// $97,250.12 for normal prices; more decimals for tiny prices like
  /// SHIB ($0.00002410) so they don't show as $0.00.
  static String price(num? value) {
    if (value == null) return '—';
    final abs = value.abs();
    final int decimals;
    if (abs >= 1 || abs == 0) {
      decimals = 2;
    } else if (abs >= 0.01) {
      decimals = 4;
    } else if (abs >= 0.0001) {
      decimals = 6;
    } else {
      decimals = 8;
    }
    return NumberFormat.currency(
      locale: 'en_US',
      symbol: r'$',
      decimalDigits: decimals,
    ).format(value);
  }

  /// $1.93T, $38.2B, $540M
  static String compactUsd(num? value) =>
      value == null ? '—' : _compact(value, prefix: r'$');

  /// 19.79M, 589.26T (supply counts, no currency symbol)
  static String compactNumber(num? value) =>
      value == null ? '—' : _compact(value);

  /// 17,284
  static String grouped(num? value) =>
      value == null ? '—' : _grouped.format(value);

  /// +2.71% / -3.18%
  static String percent(num? value, {bool showSign = true}) {
    if (value == null) return '—';
    if (isFlatPercent(value)) return '0.00%'; // avoid "-0.00%"
    final sign = showSign && value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(2)}%';
  }

  /// True when a percentage would display as 0.00%, e.g. -0.001.
  /// Such tiny moves are shown as "no change", not as up or down.
  static bool isFlatPercent(num? value) => value == null || value.abs() < 0.005;

  static const List<(double, String)> _units = [
    (1e12, 'T'),
    (1e9, 'B'),
    (1e6, 'M'),
    (1e3, 'K'),
  ];

  static String _compact(num value, {String prefix = ''}) {
    final sign = value < 0 ? '-' : '';
    final abs = value.abs().toDouble();
    for (final (size, suffix) in _units) {
      if (abs >= size) {
        return '$sign$prefix${_trim((abs / size).toStringAsFixed(2))}$suffix';
      }
    }
    return '$sign$prefix${_trim(abs.toStringAsFixed(2))}';
  }

  /// "540.00" -> "540", "38.20" -> "38.2"
  static String _trim(String fixed) {
    if (!fixed.contains('.')) return fixed;
    var out = fixed;
    while (out.endsWith('0')) {
      out = out.substring(0, out.length - 1);
    }
    if (out.endsWith('.')) out = out.substring(0, out.length - 1);
    return out;
  }
}
