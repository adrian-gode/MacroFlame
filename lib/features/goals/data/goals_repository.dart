import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/goal_type.dart';

/// Die Ziele des Nutzers (genau eine Zeile in der Tabelle).
class GoalsRepository {
  GoalsRepository(this._db);

  final AppDatabase _db;

  /// `null`, solange noch keine Ziele festgelegt wurden.
  Stream<Goal?> watch() => _db.select(_db.goals).watchSingleOrNull();

  /// Speichert die Ziele. Nicht angegebene Makros (`null`) berechnet die App.
  Future<void> save({
    required GoalType goalType,
    required double kcal,
    double? protein,
    double? carbs,
    double? fat,
  }) {
    return _db
        .into(_db.goals)
        .insertOnConflictUpdate(
          GoalsCompanion(
            id: const Value(1),
            goalType: Value(goalType),
            kcalTarget: Value(kcal),
            proteinTarget: Value(protein),
            carbsTarget: Value(carbs),
            fatTarget: Value(fat),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }
}
