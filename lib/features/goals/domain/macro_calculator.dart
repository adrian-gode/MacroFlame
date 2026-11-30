import 'goal_type.dart';

/// Kalorien pro Gramm Makronährstoff.
const double kcalPerGramProtein = 4;
const double kcalPerGramCarbs = 4;
const double kcalPerGramFat = 9;

/// Richtwerte für die automatische Berechnung. Bewusst an einer Stelle
/// gesammelt, damit sie sich leicht anpassen lassen.
abstract final class MacroDefaults {
  /// Gramm Eiweiß pro kg Körpergewicht, je nach Ziel.
  static const Map<GoalType, double> proteinPerKg = {
    GoalType.lose: 2.0, // im Defizit höher, um Muskeln zu erhalten
    GoalType.maintain: 1.8,
    GoalType.gain: 1.8,
  };

  /// Anteil der Kalorien, der standardmäßig aus Fett kommt.
  static const double fatShareOfCalories = 0.25;

  /// Untergrenze für Fett in Gramm pro kg Körpergewicht.
  static const double minFatPerKg = 0.8;
}

/// Die vier Tagesziele in kcal bzw. Gramm.
class MacroTargets {
  const MacroTargets({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.exceedsCalories,
  });

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// `true`, wenn Eiweiß und Fett allein schon mehr Kalorien ergeben als das
  /// Kalorienziel. Die Kohlenhydrate stehen dann auf 0, und die Oberfläche
  /// sollte einen Hinweis zeigen.
  final bool exceedsCalories;
}

/// Berechnet die Tagesziele.
///
/// Nur [kcal] ist Pflicht. Fehlende Werte werden so ergänzt:
/// - Eiweiß: Körpergewicht × Faktor je nach Ziel
/// - Fett: 25 % der Kalorien, aber mindestens 0,8 g/kg
/// - Kohlenhydrate: die restlichen Kalorien
MacroTargets calculateMacroTargets({
  required double kcal,
  required double bodyWeightKg,
  required GoalType goal,
  double? protein,
  double? fat,
  double? carbs,
}) {
  if (kcal <= 0) throw ArgumentError.value(kcal, 'kcal', 'muss > 0 sein');
  if (bodyWeightKg <= 0) {
    throw ArgumentError.value(bodyWeightKg, 'bodyWeightKg', 'muss > 0 sein');
  }

  final proteinG = protein ?? bodyWeightKg * MacroDefaults.proteinPerKg[goal]!;

  final fatFromShare = kcal * MacroDefaults.fatShareOfCalories / kcalPerGramFat;
  final fatMinimum = bodyWeightKg * MacroDefaults.minFatPerKg;
  final fatG = fat ?? (fatFromShare > fatMinimum ? fatFromShare : fatMinimum);

  final remainingKcal =
      kcal - proteinG * kcalPerGramProtein - fatG * kcalPerGramFat;
  final carbsG =
      carbs ?? (remainingKcal > 0 ? remainingKcal / kcalPerGramCarbs : 0.0);

  return MacroTargets(
    kcal: kcal,
    protein: proteinG,
    carbs: carbsG,
    fat: fatG,
    exceedsCalories: remainingKcal < 0,
  );
}
