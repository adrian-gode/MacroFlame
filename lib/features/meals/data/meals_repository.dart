import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/local_day.dart';
import '../../diary/data/diary_repository.dart';
import '../../foods/domain/nutrition.dart';

/// Ein Bestandteil einer eigenen Mahlzeit (auch ungespeichert im Editor).
class MealItemDraft {
  const MealItemDraft({
    required this.food,
    required this.grams,
    this.unit,
    this.unitCount,
  });

  final Food food;
  final double grams;

  /// Ohne Einheit gilt [grams] in g bzw. ml.
  final FoodUnit? unit;
  final double? unitCount;

  Nutrition get nutrition => food.per100.forGrams(grams);
}

/// Eine eigene Mahlzeit mit ihren Bestandteilen.
class MealWithItems {
  const MealWithItems({required this.meal, required this.items});

  final Meal meal;
  final List<MealItemDraft> items;

  Nutrition get total => Nutrition.sum(items.map((i) => i.nutrition));
}

class MealsRepository {
  MealsRepository(this._db);

  final AppDatabase _db;

  /// Alle Mahlzeiten nach Namen sortiert. Ein einziger Join über Mahlzeiten,
  /// Bestandteile, Lebensmittel und Einheiten: So meldet drift Änderungen in
  /// jeder dieser Tabellen und die Liste bleibt aktuell.
  Stream<List<MealWithItems>> watchAll() {
    final query =
        _db.select(_db.meals).join([
          leftOuterJoin(
            _db.mealItems,
            _db.mealItems.mealId.equalsExp(_db.meals.id),
          ),
          leftOuterJoin(
            _db.foods,
            _db.foods.id.equalsExp(_db.mealItems.foodId),
          ),
          leftOuterJoin(
            _db.foodUnits,
            _db.foodUnits.id.equalsExp(_db.mealItems.unitId),
          ),
        ])..orderBy([
          OrderingTerm.asc(_db.meals.name.collate(Collate.noCase)),
          OrderingTerm.asc(_db.meals.id),
          OrderingTerm.asc(_db.mealItems.position),
        ]);

    return query.watch().map((rows) {
      final meals = <int, MealWithItems>{};
      for (final row in rows) {
        final meal = row.readTable(_db.meals);
        final entry = meals.putIfAbsent(
          meal.id,
          () => MealWithItems(meal: meal, items: []),
        );
        final item = row.readTableOrNull(_db.mealItems);
        final food = row.readTableOrNull(_db.foods);
        if (item == null || food == null) continue;
        entry.items.add(
          MealItemDraft(
            food: food,
            grams: item.grams,
            unit: row.readTableOrNull(_db.foodUnits),
            unitCount: item.unitCount,
          ),
        );
      }
      return meals.values.toList();
    });
  }

  /// Legt eine Mahlzeit an ([id] = null) oder ersetzt Name und Bestandteile
  /// einer vorhandenen. Liefert die ID.
  Future<int> save({
    int? id,
    required String name,
    required List<MealItemDraft> items,
  }) {
    return _db.transaction(() async {
      final mealId =
          id ??
          await _db.into(_db.meals).insert(MealsCompanion.insert(name: name));
      if (id != null) {
        await (_db.update(_db.meals)..where((m) => m.id.equals(id))).write(
          MealsCompanion(name: Value(name)),
        );
        await (_db.delete(
          _db.mealItems,
        )..where((i) => i.mealId.equals(id))).go();
      }
      await _db.batch((batch) {
        batch.insertAll(_db.mealItems, [
          for (final (index, item) in items.indexed)
            MealItemsCompanion.insert(
              mealId: mealId,
              foodId: item.food.id,
              grams: item.grams,
              position: Value(index),
              unitId: Value(item.unit?.id),
              unitCount: Value(item.unit == null ? null : item.unitCount),
            ),
        ]);
      });
      return mealId;
    });
  }

  /// Bestandteile werden durch `ON DELETE CASCADE` mitgelöscht.
  Future<void> delete(int id) =>
      (_db.delete(_db.meals)..where((m) => m.id.equals(id))).go();

  /// Trägt alle Bestandteile als einzelne Einträge ins Tagebuch ein. So lässt
  /// sich danach jede Menge einzeln anpassen, ohne die Vorlage zu ändern.
  Future<void> logToDiary(
    MealWithItems meal, {
    required LocalDay day,
    required int slot,
    required DiaryRepository diary,
  }) {
    return _db.transaction(() async {
      for (final item in meal.items) {
        await diary.addFood(
          day: day,
          slot: slot,
          food: item.food,
          grams: item.grams,
          unit: item.unit,
          unitCount: item.unitCount,
        );
      }
    });
  }
}
