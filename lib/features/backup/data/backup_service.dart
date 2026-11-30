import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => 'BackupException: $message';
}

/// Was in einem Backup steckt, für die Rückfrage vor dem Wiederherstellen.
class BackupSummary {
  const BackupSummary({
    required this.exportedAt,
    required this.diaryEntries,
    required this.foods,
    required this.weightEntries,
  });

  final DateTime exportedAt;
  final int diaryEntries;
  final int foods;
  final int weightEntries;
}

/// Sichert alle Daten als JSON-Datei und stellt sie wieder her.
///
/// Aufbau der Datei:
/// ```json
/// { "format": "tracking_app_backup", "version": 1, "schemaVersion": 1,
///   "exportedAt": "2026-11-30T18:00:00.000",
///   "data": { "foods": [...], "diary_entries": [...], ... } }
/// ```
/// [schemaVersion] ist die Datenbankversion beim Export. Eine neuere App
/// kann ältere Backups lesen; ein Backup aus einer neueren App wird
/// abgelehnt, statt Daten falsch zu übernehmen.
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const formatName = 'tracking_app_backup';
  static const formatVersion = 1;

  Future<String> exportJson({DateTime? now}) async {
    Future<List<Map<String, dynamic>>> rows<T extends Table, D>(
      TableInfo<T, D> table,
    ) async => [
      for (final row in await _db.select(table).get())
        (row as DataClass).toJson(),
    ];

    final data = {
      'foods': await rows(_db.foods),
      'food_units': await rows(_db.foodUnits),
      'meals': await rows(_db.meals),
      'meal_items': await rows(_db.mealItems),
      'diary_entries': await rows(_db.diaryEntries),
      'weight_entries': await rows(_db.weightEntries),
      'goals': await rows(_db.goals),
      'app_settings': await rows(_db.appSettings),
    };
    return const JsonEncoder.withIndent(' ').convert({
      'format': formatName,
      'version': formatVersion,
      'schemaVersion': _db.schemaVersion,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'data': data,
    });
  }

  /// Prüft die Datei und liefert eine Zusammenfassung, ohne etwas zu ändern.
  BackupSummary inspect(String json) {
    final backup = _parse(json);
    return BackupSummary(
      exportedAt: backup.exportedAt,
      diaryEntries: backup.diaryEntries.length,
      foods: backup.foods.length,
      weightEntries: backup.weightEntries.length,
    );
  }

  /// Ersetzt **alle** Daten durch den Inhalt des Backups. Erst wird die
  /// ganze Datei gelesen und geprüft; ist etwas kaputt, bleibt alles wie es
  /// war. Das Ersetzen selbst läuft in einer Transaktion: Entweder alles
  /// oder nichts.
  Future<void> restore(String json) async {
    final b = _parse(json);
    await _db.transaction(() async {
      // Erst abhängige Tabellen leeren, dann die, auf die verwiesen wird.
      for (final TableInfo table in [
        _db.diaryEntries,
        _db.mealItems,
        _db.foodUnits,
        _db.meals,
        _db.foods,
        _db.weightEntries,
        _db.goals,
        _db.appSettings,
      ]) {
        await _db.delete(table).go();
      }
      await _db.batch((batch) {
        batch
          ..insertAll(_db.foods, b.foods)
          ..insertAll(_db.foodUnits, b.foodUnits)
          ..insertAll(_db.meals, b.meals)
          ..insertAll(_db.mealItems, b.mealItems)
          ..insertAll(_db.diaryEntries, b.diaryEntries)
          ..insertAll(_db.weightEntries, b.weightEntries)
          ..insertAll(_db.goals, b.goals)
          ..insertAll(_db.appSettings, b.appSettings);
      });
      // Ältere Backups ohne Einstellungen: Standardwerte anlegen.
      await _db
          .into(_db.appSettings)
          .insert(
            const AppSettingsCompanion(id: Value(1)),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  _ParsedBackup _parse(String json) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw const BackupException('Die Datei ist kein gültiges Backup.');
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != formatName) {
      throw const BackupException('Die Datei ist kein Backup dieser App.');
    }
    final version = decoded['version'];
    final schema = decoded['schemaVersion'];
    if (version is! int ||
        version > formatVersion ||
        schema is! int ||
        schema > _db.schemaVersion) {
      throw const BackupException(
        'Das Backup stammt aus einer neueren App-Version. '
        'Aktualisiere die App und versuche es erneut.',
      );
    }

    try {
      final data = decoded['data'] as Map<String, dynamic>;
      List<T> list<T>(String key, T Function(Map<String, dynamic>) fromJson) =>
          [
            for (final row in (data[key] as List? ?? const []))
              fromJson(row as Map<String, dynamic>),
          ];
      return _ParsedBackup(
        exportedAt: DateTime.parse(decoded['exportedAt'] as String),
        foods: list('foods', Food.fromJson),
        foodUnits: list('food_units', FoodUnit.fromJson),
        meals: list('meals', Meal.fromJson),
        mealItems: list('meal_items', MealItem.fromJson),
        diaryEntries: list('diary_entries', DiaryEntry.fromJson),
        weightEntries: list('weight_entries', WeightEntry.fromJson),
        goals: list('goals', Goal.fromJson),
        appSettings: list('app_settings', AppSetting.fromJson),
      );
    } catch (_) {
      throw const BackupException(
        'Das Backup ist beschädigt und kann nicht gelesen werden.',
      );
    }
  }
}

class _ParsedBackup {
  const _ParsedBackup({
    required this.exportedAt,
    required this.foods,
    required this.foodUnits,
    required this.meals,
    required this.mealItems,
    required this.diaryEntries,
    required this.weightEntries,
    required this.goals,
    required this.appSettings,
  });

  final DateTime exportedAt;
  final List<Food> foods;
  final List<FoodUnit> foodUnits;
  final List<Meal> meals;
  final List<MealItem> mealItems;
  final List<DiaryEntry> diaryEntries;
  final List<WeightEntry> weightEntries;
  final List<Goal> goals;
  final List<AppSetting> appSettings;
}
