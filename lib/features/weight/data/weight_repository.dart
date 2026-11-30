import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/local_day.dart';

/// Gewichtseinträge: höchstens einer pro Tag.
class WeightRepository {
  WeightRepository(this._db);

  final AppDatabase _db;

  /// Das zuletzt eingetragene Gewicht (neuester Tag).
  Stream<WeightEntry?> watchLatest() {
    final query = _db.select(_db.weightEntries)
      ..orderBy([(w) => OrderingTerm.desc(w.day)])
      ..limit(1);
    return query.watchSingleOrNull();
  }

  /// Alle Einträge, ältester zuerst.
  Stream<List<WeightEntry>> watchAll() {
    final query = _db.select(_db.weightEntries)
      ..orderBy([(w) => OrderingTerm.asc(w.day)]);
    return query.watch();
  }

  /// Ändert einen Eintrag. Wechselt der Tag, wird der alte Eintrag entfernt;
  /// steht am neuen Tag schon ein Wert, wird er ersetzt.
  Future<void> updateEntry(WeightEntry entry, LocalDay day, double weightKg) {
    return _db.transaction(() async {
      if (day != entry.day) await delete(entry);
      await setWeight(day, weightKg);
    });
  }

  Future<void> delete(WeightEntry entry) =>
      (_db.delete(_db.weightEntries)..where((w) => w.id.equals(entry.id))).go();

  /// Stellt einen gelöschten Eintrag wieder her (für „Rückgängig“).
  Future<void> restore(WeightEntry entry) =>
      _db.into(_db.weightEntries).insertOnConflictUpdate(entry);

  /// Trägt das Gewicht für [day] ein; ein vorhandener Wert wird ersetzt.
  Future<void> setWeight(LocalDay day, double weightKg) {
    return _db
        .into(_db.weightEntries)
        .insert(
          WeightEntriesCompanion.insert(day: day, weightKg: weightKg),
          onConflict: DoUpdate(
            (_) => WeightEntriesCompanion(weightKg: Value(weightKg)),
            target: [_db.weightEntries.day],
          ),
        );
  }
}
