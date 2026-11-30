import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/features/streak/domain/streak_calculator.dart';

void main() {
  const today = LocalDay(2026, 11, 30);
  List<LocalDay> lastDays(int count, {int offset = 0}) => [
    for (var i = 0; i < count; i++) today.addDays(-i - offset),
  ];

  group('calculateStreak', () {
    test('ohne Einträge gibt es keine Serie', () {
      final s = calculateStreak([], today);
      expect(s.current, 0);
      expect(s.longest, 0);
      expect(s.tier, 0);
    });

    test('zählt aufeinanderfolgende Tage bis heute', () {
      expect(calculateStreak(lastDays(5), today).current, 5);
    });

    test('Serie läuft weiter, wenn heute noch nichts eingetragen ist', () {
      expect(calculateStreak(lastDays(4, offset: 1), today).current, 4);
    });

    test('ein ganzer fehlender Tag beendet die Serie', () {
      final s = calculateStreak(lastDays(4, offset: 2), today);
      expect(s.current, 0);
      expect(s.longest, 4);
    });

    test('merkt sich die längste Serie', () {
      final days = [...lastDays(2), ...lastDays(10, offset: 5)];
      final s = calculateStreak(days, today);
      expect(s.current, 2);
      expect(s.longest, 10);
    });

    test('Stufen für das Icon', () {
      expect(calculateStreak(lastDays(2), today).tier, 0);
      expect(calculateStreak(lastDays(3), today).tier, 1);
      expect(calculateStreak(lastDays(7), today).tier, 2);
      expect(calculateStreak(lastDays(30), today).tier, 4);
      expect(calculateStreak(lastDays(400), today).tier, 6);
    });

    test('merkt sich, ob heute schon getrackt wurde', () {
      expect(calculateStreak(lastDays(3), today).trackedToday, isTrue);
      expect(
        calculateStreak(lastDays(3, offset: 1), today).trackedToday,
        isFalse,
      );
    });
  });
}
