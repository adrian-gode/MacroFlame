import '../../../core/database/app_database.dart';

/// Kalorien und Makros einer Menge (oder pro 100 g).
class Nutrition {
  const Nutrition({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  static const zero = Nutrition(kcal: 0, protein: 0, carbs: 0, fat: 0);

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  Nutrition operator +(Nutrition other) => Nutrition(
    kcal: kcal + other.kcal,
    protein: protein + other.protein,
    carbs: carbs + other.carbs,
    fat: fat + other.fat,
  );

  Nutrition scale(double factor) => Nutrition(
    kcal: kcal * factor,
    protein: protein * factor,
    carbs: carbs * factor,
    fat: fat * factor,
  );

  /// Nährwerte für [grams], wenn diese Werte pro 100 g gelten.
  Nutrition forGrams(double grams) => scale(grams / 100);

  static Nutrition sum(Iterable<Nutrition> values) =>
      values.fold(zero, (a, b) => a + b);
}

extension FoodNutrition on Food {
  Nutrition get per100 => Nutrition(
    kcal: kcalPer100,
    protein: proteinPer100,
    carbs: carbsPer100,
    fat: fatPer100,
  );

  /// Grundeinheit: Gramm, bei Getränken Milliliter.
  String get baseUnit => isLiquid ? 'ml' : 'g';
}

extension DiaryEntryNutrition on DiaryEntry {
  Nutrition get nutrition =>
      Nutrition(kcal: kcal, protein: protein, carbs: carbs, fat: fat);
}
