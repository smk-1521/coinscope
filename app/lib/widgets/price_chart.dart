import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models/price_point.dart';

/// Interactive line chart: drag a finger across it to see price and time.
/// Green if the price ended higher than it started, red if lower.
class PriceChart extends StatelessWidget {
  const PriceChart({super.key, required this.points, required this.range});

  final List<PricePoint> points;
  final ChartRange range;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final isUp = points.last.price >= points.first.price;
    final lineColor = isUp ? AppColors.gain : AppColors.loss;

    final spots = [
      for (final p in points)
        FlSpot(p.time.millisecondsSinceEpoch.toDouble(), p.price),
    ];

    var minY = points.map((p) => p.price).reduce(math.min);
    var maxY = points.map((p) => p.price).reduce(math.max);
    // A flat line (e.g. a stablecoin) still needs some height.
    final spread = maxY - minY;
    final padding = spread == 0
        ? math.max(maxY.abs() * 0.01, 1e-8)
        : spread * 0.08;
    minY -= padding;
    maxY += padding;

    final minX = spots.first.x;
    final maxX = spots.last.x;
    final axisLabel = _axisFormat(range);
    final tooltipTime = _tooltipFormat(range);
    final labelStyle = TextStyle(color: scheme.onSurfaceVariant, fontSize: 11);

    return LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY) / 4,
          getDrawingHorizontalLine: (value) => FlLine(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: math.max((maxX - minX) / 3, 1.0),
              getTitlesWidget: (value, meta) {
                // Skip the labels at the very edges; they get clipped.
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                final time = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(axisLabel.format(time), style: labelStyle),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (spot) => scheme.inverseSurface,
            getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
              final time = DateTime.fromMillisecondsSinceEpoch(spot.x.toInt());
              return LineTooltipItem(
                '${Formatters.price(spot.y)}\n',
                TextStyle(
                  color: scheme.onInverseSurface,
                  fontWeight: FontWeight.w700,
                ),
                children: [
                  TextSpan(
                    text: tooltipTime.format(time),
                    style: TextStyle(
                      color: scheme.onInverseSurface.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: lineColor,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  lineColor.withValues(alpha: 0.25),
                  lineColor.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static DateFormat _axisFormat(ChartRange range) => switch (range) {
    ChartRange.day => DateFormat.Hm(),
    ChartRange.week || ChartRange.month => DateFormat.MMMd(),
    ChartRange.year => DateFormat('MMM yy'),
  };

  static DateFormat _tooltipFormat(ChartRange range) => switch (range) {
    ChartRange.day || ChartRange.week => DateFormat('d MMM, HH:mm'),
    ChartRange.month || ChartRange.year => DateFormat('d MMM yyyy'),
  };
}
