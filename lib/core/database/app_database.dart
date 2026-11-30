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
  ///
  /// Versionen:
  /// 1. Erste Version
  /// 2. `meal_items.unit_id` und `meal_items.unit_count` (Portionen in
  ///    eigenen Mahlzeiten)
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Schritt für Schritt: Ein Nutzer kann mehrere Versionen überspringen,
    // dann laufen alle fehlenden Schritte nacheinander.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(mealItems, mealItems.unitId);
        await m.addColumn(mealItems, mealItems.unitCount);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');

      // Einstellungszeile mit Standardwerten anlegen, falls sie fehlt.
      // Die ID muss ausdrücklich 1 sein: Bei einer `INTEGER PRIMARY KEY`-
      // Spalte ignoriert SQLite den Standardwert und vergibt die nächste
      // freie Nummer. Dann entstand bei jedem Start eine neue Zeile.
      await into(appSettings).insert(
        const AppSettingsCompanion(id: Value(1)),
        mode: InsertMode.insertOrIgnore,
      );
      // Aufräumen nach diesem Fehler (frühe Testversionen): Es darf nur
      // die Zeile mit ID 1 geben.
      await (delete(appSettings)..where((s) => s.id.isNotValue(1))).go();
    },
  );
}
