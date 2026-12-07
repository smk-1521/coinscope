import 'package:coinscope/core/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Formatters.price', () {
    test('uses two decimals and grouping for normal prices', () {
      expect(Formatters.price(97250.12), r'$97,250.12');
      expect(Formatters.price(1), r'$1.00');
    });

    test('shows more decimals for tiny prices', () {
      expect(Formatters.price(0.3842), r'$0.3842');
      expect(Formatters.price(0.0000241), r'$0.00002410');
    });

    test('shows a dash for missing values', () {
      expect(Formatters.price(null), '—');
    });
  });

  group('Formatters.compactUsd', () {
    test('abbreviates large values and trims trailing zeros', () {
      expect(Formatters.compactUsd(1934000000000), r'$1.93T');
      expect(Formatters.compactUsd(38200000000), r'$38.2B');
      expect(Formatters.compactUsd(540000000), r'$540M');
      expect(Formatters.compactUsd(1500), r'$1.5K');
      expect(Formatters.compactUsd(12.5), r'$12.5');
    });
  });

  group('Formatters.percent', () {
    test('adds a plus sign to positive values', () {
      expect(Formatters.percent(2.714), '+2.71%');
      expect(Formatters.percent(-3.18), '-3.18%');
      expect(Formatters.percent(2.7, showSign: false), '2.70%');
    });

    test('tiny changes count as no change', () {
      expect(Formatters.percent(-0.001), '0.00%');
      expect(Formatters.percent(0.004), '0.00%');
      expect(Formatters.isFlatPercent(-0.001), isTrue);
      expect(Formatters.isFlatPercent(0.01), isFalse);
      expect(Formatters.isFlatPercent(-0.006), isFalse);
    });
  });
}
