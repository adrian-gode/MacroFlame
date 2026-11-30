import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/local_day.dart';

void main() {
  group('LocalDay', () {
    test('formatiert und parst YYYY-MM-DD', () {
      const day = LocalDay(2026, 3, 7);
      expect(day.toString(), '2026-03-07');
      expect(LocalDay.parse('2026-03-07'), day);
    });

    test('Tageswechsel um Mitternacht ist Standard', () {
      expect(
        LocalDay.fromDateTime(DateTime(2026, 11, 30, 0, 30)),
        const LocalDay(2026, 11, 30),
      );
    });

    test('mit späterem Tageswechsel zählt die Nacht zum Vortag', () {
      expect(
        LocalDay.fromDateTime(DateTime(2026, 11, 30, 2, 59), dayStartHour: 3),
        const LocalDay(2026, 11, 29),
      );
      expect(
        LocalDay.fromDateTime(DateTime(2026, 11, 30, 3, 0), dayStartHour: 3),
        const LocalDay(2026, 11, 30),
      );
    });

    test('rechnet über Monats-, Jahres- und Zeitumstellungsgrenzen', () {
      expect(const LocalDay(2026, 12, 31).next, const LocalDay(2027, 1, 1));
      expect(const LocalDay(2028, 3, 1).previous, const LocalDay(2028, 2, 29));
      // Zeitumstellung in Deutschland: 29.03.2026 und 25.10.2026
      expect(const LocalDay(2026, 3, 29).next, const LocalDay(2026, 3, 30));
      expect(const LocalDay(2026, 10, 25).next, const LocalDay(2026, 10, 26));
      expect(
        const LocalDay(2027, 1, 1).differenceInDays(const LocalDay(2026, 1, 1)),
        365,
      );
    });

    test('sortiert chronologisch', () {
      final days = [
        const LocalDay(2026, 12, 1),
        const LocalDay(2026, 2, 10),
        const LocalDay(2025, 12, 31),
      ]..sort();
      expect(days.map((d) => d.toString()), [
        '2025-12-31',
        '2026-02-10',
        '2026-12-01',
      ]);
    });
  });
}
