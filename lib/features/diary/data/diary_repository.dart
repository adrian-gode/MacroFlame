import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/local_day.dart';
import '../../foods/domain/nutrition.dart';

/// Lesen und Schreiben von Tagebucheinträgen.
class DiaryRepository {
  DiaryRepository(this._db);

  final AppDatabase _db;

  Stream<List<DiaryEntry>> watchDay(LocalDay day) {
    final query = _db.select(_db.diaryEntries)
      ..where((e) => e.day.equalsValue(day))
      ..orderBy([
        (e) => OrderingTerm.asc(e.slot),
        (e) => OrderingTerm.asc(e.createdAt),
        (e) => OrderingTerm.asc(e.id),
      ]);
    return query.watch();
  }

  /// Alle Tage mit mindestens einem Eintrag (für die Streak).
  Stream<List<LocalDay>> watchTrackedDays() {
    final day = _db.diaryEntries.day;
    final query = _db.selectOnly(_db.diaryEntries, distinct: true)
      ..addColumns([day]);
    return query.watch().map(
      (rows) => [for (final row in rows) row.readWithConverter(day)!],
    );
  }

  /// Trägt [grams] eines Lebensmittels ein. Mit [unit] wird die Menge als
  /// „[unitCount] × Einheit“ angezeigt, sonst in g bzw. ml.
  ///
  /// Merkt sich Menge und Einheit am Lebensmittel, damit sie beim nächsten
  /// Mal vorausgefüllt sind.
  Future<void> addFood({
    required LocalDay day,
    required int slot,
    required Food food,
    required double grams,
    FoodUnit? unit,
    double? unitCount,
  }) {
    final n = food.per100.forGrams(grams);
    return _db.transaction(() async {
      await _db
          .into(_db.diaryEntries)
          .insert(
            DiaryEntriesCompanion.insert(
              day: day,
              slot: slot,
              foodId: Value(food.id),
              name: food.name,
              grams: Value(grams),
              unitName: Value(unit?.name ?? food.baseUnit),
              unitCount: Value(unit != null ? unitCount : grams),
              kcal: n.kcal,
              protein: n.protein,
              carbs: n.carbs,
              fat: n.fat,
            ),
          );
      await (_db.update(_db.foods)..where((f) => f.id.equals(food.id))).write(
        FoodsCompanion.custom(
          lastUnitId: Variable<int>(unit?.id),
          lastUnitCount: Variable<double>(unit != null ? unitCount : null),
          lastGrams: Variable<double>(grams),
          lastUsedAt: Variable<DateTime>(DateTime.now()),
          useCount: _db.foods.useCount + const Constant(1),
        ),
      );
    });
  }

  /// Schnelleintrag ohne Lebensmittel, z. B. fürs Restaurant.
  Future<void> addQuick({
    required LocalDay day,
    required int slot,
    required String name,
    required Nutrition nutrition,
  }) {
    return _db
        .into(_db.diaryEntries)
        .insert(
          DiaryEntriesCompanion.insert(
            day: day,
            slot: slot,
            name: name,
            kcal: nutrition.kcal,
            protein: nutrition.protein,
            carbs: nutrition.carbs,
            fat: nutrition.fat,
          ),
        );
  }

  /// Ändert die Menge eines Lebensmittel-Eintrags und rechnet die Nährwerte
  /// neu aus den aktuellen Werten des Lebensmittels.
  Future<void> updateFood({
    required DiaryEntry entry,
    required Food food,
    required double grams,
    FoodUnit? unit,
    double? unitCount,
  }) {
    final n = food.per100.forGrams(grams);
    return (_db.update(
      _db.diaryEntries,
    )..where((e) => e.id.equals(entry.id))).write(
      DiaryEntriesCompanion(
        grams: Value(grams),
        unitName: Value(unit?.name ?? food.baseUnit),
        unitCount: Value(unit != null ? unitCount : grams),
        kcal: Value(n.kcal),
        protein: Value(n.protein),
        carbs: Value(n.carbs),
        fat: Value(n.fat),
      ),
    );
  }

  /// Ändert Name und Nährwerte eines Schnelleintrags.
  Future<void> updateQuick({
    required DiaryEntry entry,
    required String name,
    required Nutrition nutrition,
  }) {
    return (_db.update(
      _db.diaryEntries,
    )..where((e) => e.id.equals(entry.id))).write(
      DiaryEntriesCompanion(
        name: Value(name),
        kcal: Value(nutrition.kcal),
        protein: Value(nutrition.protein),
        carbs: Value(nutrition.carbs),
        fat: Value(nutrition.fat),
      ),
    );
  }

  Future<void> delete(DiaryEntry entry) =>
      (_db.delete(_db.diaryEntries)..where((e) => e.id.equals(entry.id))).go();

  /// Stellt einen gelöschten Eintrag wieder her (für „Rückgängig“).
  Future<void> restore(DiaryEntry entry) =>
      _db.into(_db.diaryEntries).insert(entry);
}
