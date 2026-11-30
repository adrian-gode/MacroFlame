import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// Ändert die App-Einstellungen (genau eine Zeile mit ID 1).
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<void> _write(AppSettingsCompanion values) =>
      (_db.update(_db.appSettings)..where((s) => s.id.equals(1))).write(values);

  /// Uhrzeit 0–23, ab der ein neuer Tag beginnt.
  Future<void> setDayStartHour(int hour) {
    RangeError.checkValueInInterval(hour, 0, 23, 'hour');
    return _write(AppSettingsCompanion(dayStartHour: Value(hour)));
  }

  /// Anzahl Mahlzeiten, die jeder Tag mindestens zeigt.
  Future<void> setDefaultMealSlots(int count) {
    RangeError.checkValueInInterval(count, 1, 10, 'count');
    return _write(AppSettingsCompanion(defaultMealSlots: Value(count)));
  }

  Future<void> setStreakEnabled(bool enabled) =>
      _write(AppSettingsCompanion(streakEnabled: Value(enabled)));
}
