import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/features/weight/domain/weight_trend.dart';

void main() {
  const start = LocalDay(2026, 11, 1);
  WeightPoint p(int dayOffset, double kg) =>
      WeightPoint(start.addDays(dayOffset), kg);

  group('movingAverage', () {
    test('mittelt über die letzten 7 Kalendertage', () {
      final trend = movingAverage([
        p(0, 80),
        p(1, 82),
        p(2, 81),
        p(7, 79), // Tag 7: Fenster Tag 1–7 → 82, 81, 79
      ]);
      expect(trend.map((t) => t.weightKg), [80, 81, 81, closeTo(80.67, 0.01)]);
    });

    test('nach einer Lücke zählen alte Werte nicht mehr', () {
      final trend = movingAverage([p(0, 85), p(20, 80)]);
      expect(trend.last.weightKg, 80);
    });

    test('sortiert unsortierte Eingaben', () {
      final trend = movingAverage([p(2, 81), p(0, 80)]);
      expect(trend.first.day, start);
      expect(trend.last.weightKg, 80.5);
    });

    test('leere Liste bleibt leer', () {
      expect(movingAverage([]), isEmpty);
    });
  });

  group('trendChange', () {
    test('Veränderung gegenüber vor 7 Tagen', () {
      final trend = [p(0, 82), p(3, 81.5), p(7, 81), p(10, 80.5)];
      // Letzter Wert Tag 10, Vergleich: letzter Wert bis Tag 3 → 81,5
      expect(trendChange(trend), closeTo(-1.0, 0.001));
    });

    test('nimmt den ersten Wert, wenn es noch keine 7 Tage gibt', () {
      expect(trendChange([p(0, 80), p(2, 80.4)]), closeTo(0.4, 0.001));
    });

    test('ohne zwei verschiedene Tage keine Aussage', () {
      expect(trendChange([p(0, 80)]), isNull);
      expect(trendChange([]), isNull);
    });
  });
}
