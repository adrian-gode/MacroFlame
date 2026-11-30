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
