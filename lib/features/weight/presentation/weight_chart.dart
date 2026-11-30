import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/local_day.dart';
import '../../../shared/format.dart';
import '../domain/weight_trend.dart';

/// Zeitraum, der im Diagramm angezeigt wird.
enum WeightRange {
  month('1 M', 30),
  quarter('3 M', 91),
  year('1 J', 365),
  all('Alle', null);

  const WeightRange(this.label, this.days);

  final String label;

  /// `null` = alles anzeigen.
  final int? days;
}

/// Gewichtsverlauf: Messwerte als Punkte, der 7-Tage-Trend als Linie.
class WeightChart extends StatelessWidget {
  const WeightChart({
    super.key,
    required this.entries,
    required this.trend,
    required this.range,
    required this.today,
  });

  final List<WeightPoint> entries;
  final List<WeightPoint> trend;
  final WeightRange range;
  final LocalDay today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final days = range.days;
    final from = days == null ? entries.first.day : today.addDays(-(days - 1));
    bool visible(WeightPoint p) => !p.day.isBefore(from);
    final shownEntries = entries.where(visible).toList();
    final shownTrend = trend.where(visible).toList();

    if (shownEntries.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text(
            'Keine Einträge in diesem Zeitraum.',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ),
      );
    }

    // x-Achse: Tage seit Beginn des Zeitraums.
    double x(LocalDay day) => day.differenceInDays(from).toDouble();
    final maxX = max(x(today), x(shownEntries.last.day));
    final weights = [
      ...shownEntries.map((p) => p.weightKg),
      ...shownTrend.map((p) => p.weightKg),
    ];
    final minY = (weights.reduce(min) - 1).floorToDouble();
    final maxY = (weights.reduce(max) + 1).ceilToDouble();
    final yInterval = max(1.0, ((maxY - minY) / 4).roundToDouble());
    final xInterval = max(1.0, (maxX / 3).roundToDouble());
    final dateFormat = DateFormat(maxX > 120 ? 'MMM yy' : 'd. MMM', 'de');

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: max(maxX, 1),
          minY: minY,
          maxY: maxY,
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: yInterval,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: colors.outlineVariant, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: yInterval,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    formatWhole(value),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: xInterval,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    dateFormat.format(from.addDays(value.round()).toDateTime()),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              fitInsideHorizontally: true,
              getTooltipColor: (_) => colors.inverseSurface,
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    '${spot.barIndex == 0 ? 'Trend' : 'Gewogen'}: '
                    '${formatDecimal(spot.y)} kg',
                    TextStyle(color: colors.onInverseSurface),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            // Trend: kräftige, geglättete Linie.
            LineChartBarData(
              spots: [for (final p in shownTrend) FlSpot(x(p.day), p.weightKg)],
              color: colors.primary,
              barWidth: 3,
              isCurved: true,
              preventCurveOverShooting: true,
              dotData: const FlDotData(show: false),
            ),
            // Messwerte: nur Punkte, keine Linie.
            LineChartBarData(
              spots: [
                for (final p in shownEntries) FlSpot(x(p.day), p.weightKg),
              ],
              color: Colors.transparent,
              barWidth: 0,
              dotData: FlDotData(
                getDotPainter: (spot, percent, bar, index) =>
                    FlDotCirclePainter(
                      radius: 3,
                      color: colors.primary.withValues(alpha: 0.45),
                      strokeWidth: 0,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
