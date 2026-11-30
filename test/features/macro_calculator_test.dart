import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/features/goals/domain/goal_type.dart';
import 'package:tracking_app/features/goals/domain/macro_calculator.dart';

void main() {
  group('calculateMacroTargets', () {
    test('berechnet alles aus Kalorien und Gewicht (Abnehmen)', () {
      final t = calculateMacroTargets(
        kcal: 2600,
        bodyWeightKg: 80,
        goal: GoalType.lose,
      );
      expect(t.protein, 160); // 80 kg × 2,0
      expect(t.fat, closeTo(72.2, 0.1)); // 25 % von 2600 kcal ÷ 9
      // Rest: 2600 − 160×4 − 72,2×9 = 1310 kcal ÷ 4
      expect(t.carbs, closeTo(327.5, 0.1));
      expect(t.exceedsCalories, isFalse);
    });

    test('Zunehmen nutzt den niedrigeren Eiweißfaktor', () {
      final t = calculateMacroTargets(
        kcal: 3000,
        bodyWeightKg: 75,
        goal: GoalType.gain,
      );
      expect(t.protein, 135); // 75 kg × 1,8
    });

    test('Fett fällt nicht unter 0,8 g/kg', () {
      final t = calculateMacroTargets(
        kcal: 1500,
        bodyWeightKg: 100,
        goal: GoalType.lose,
      );
      // 25 % von 1500 kcal wären nur 41,7 g
      expect(t.fat, 80);
    });

    test('eigene Werte haben Vorrang', () {
      final t = calculateMacroTargets(
        kcal: 2500,
        bodyWeightKg: 80,
        goal: GoalType.maintain,
        protein: 180,
        fat: 70,
      );
      expect(t.protein, 180);
      expect(t.fat, 70);
      expect(t.carbs, closeTo((2500 - 180 * 4 - 70 * 9) / 4, 0.001));
    });

    test('meldet, wenn Eiweiß und Fett die Kalorien übersteigen', () {
      final t = calculateMacroTargets(
        kcal: 1000,
        bodyWeightKg: 90,
        goal: GoalType.lose,
      );
      expect(t.carbs, 0);
      expect(t.exceedsCalories, isTrue);
    });

    test('lehnt ungültige Eingaben ab', () {
      expect(
        () => calculateMacroTargets(
          kcal: 0,
          bodyWeightKg: 80,
          goal: GoalType.lose,
        ),
        throwsArgumentError,
      );
    });
  });
}
