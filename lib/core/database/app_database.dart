import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/goals/domain/goal_type.dart';
import '../local_day.dart';
import 'tables.dart';

export 'tables.dart' show FoodSource;

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Foods,
    FoodUnits,
    Meals,
    MealItems,
    DiaryEntries,
    WeightEntries,
    Goals,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Ohne [executor] wird die Datenbankdatei auf dem Gerät benutzt.
  /// Tests übergeben eine In-Memory-Datenbank.
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'tracking_app'));

  /// Bei jeder Änderung am Schema erhöhen und unten eine Migration ergänzen.
  /// Sobald echte Nutzer Daten haben, darf nichts mehr verloren gehen.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Einstellungszeile mit Standardwerten anlegen, falls sie fehlt.
      await into(
        appSettings,
      ).insert(const AppSettingsCompanion(), mode: InsertMode.insertOrIgnore);
    },
  );
}
