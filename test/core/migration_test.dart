import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tracking_app/core/database/app_database.dart';

/// Baut eine Datenbankdatei im Format von Schemaversion 1 nach, wie sie
/// auf Geräten mit älteren App-Versionen liegt.
void createVersion1(File file) {
  final db = sqlite3.open(file.path);
  db.execute('''
    CREATE TABLE foods (
      id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL, brand TEXT, barcode TEXT UNIQUE,
      source TEXT NOT NULL, is_liquid INTEGER NOT NULL DEFAULT 0,
      kcal_per100 REAL NOT NULL, protein_per100 REAL NOT NULL,
      carbs_per100 REAL NOT NULL, fat_per100 REAL NOT NULL,
      last_unit_id INTEGER, last_unit_count REAL, last_grams REAL,
      last_used_at INTEGER, use_count INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)));
    CREATE TABLE food_units (
      id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
      food_id INTEGER NOT NULL REFERENCES foods (id) ON DELETE CASCADE,
      name TEXT NOT NULL, grams REAL NOT NULL);
    CREATE TABLE meals (
      id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
      created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)));
    CREATE TABLE meal_items (
      id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
      meal_id INTEGER NOT NULL REFERENCES meals (id) ON DELETE CASCADE,
      food_id INTEGER NOT NULL REFERENCES foods (id) ON DELETE CASCADE,
      grams REAL NOT NULL, position INTEGER NOT NULL DEFAULT 0);
    CREATE TABLE diary_entries (
      id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL,
      slot INTEGER NOT NULL,
      food_id INTEGER REFERENCES foods (id) ON DELETE SET NULL,
      name TEXT NOT NULL, grams REAL, unit_name TEXT, unit_count REAL,
      kcal REAL NOT NULL, protein REAL NOT NULL, carbs REAL NOT NULL,
      fat REAL NOT NULL,
      created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)));
    CREATE INDEX diary_entries_day ON diary_entries (day);
    CREATE TABLE weight_entries (
      id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL UNIQUE,
      weight_kg REAL NOT NULL,
      created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)));
    CREATE TABLE goals (
      id INTEGER NOT NULL DEFAULT 1, goal_type TEXT NOT NULL,
      kcal_target REAL NOT NULL, protein_target REAL, carbs_target REAL,
      fat_target REAL,
      updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
      PRIMARY KEY (id));
    CREATE TABLE app_settings (
      id INTEGER NOT NULL DEFAULT 1, day_start_hour INTEGER NOT NULL DEFAULT 0,
      default_meal_slots INTEGER NOT NULL DEFAULT 3,
      streak_enabled INTEGER NOT NULL DEFAULT 1, PRIMARY KEY (id));

    INSERT INTO foods (id, name, source, kcal_per100, protein_per100, carbs_per100, fat_per100)
      VALUES (1, 'Haferflocken', 'openFoodFacts', 372, 13.5, 58.7, 7);
    INSERT INTO meals (id, name) VALUES (1, 'Porridge');
    INSERT INTO meal_items (meal_id, food_id, grams) VALUES (1, 1, 80);
    INSERT INTO diary_entries (day, slot, name, kcal, protein, carbs, fat)
      VALUES ('2026-11-30', 0, 'Döner', 850, 40, 80, 38);
    INSERT INTO app_settings (id) VALUES (1);
    PRAGMA user_version = 1;
  ''');
  db.close();
}

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('tracking_app_migration');
    file = File('${dir.path}/app.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('Version 1 → 2: neue Spalten, alle Daten bleiben erhalten', () async {
    createVersion1(file);

    final db = AppDatabase(NativeDatabase(file));
    final item = await db.select(db.mealItems).getSingle();
    expect(item.grams, 80);
    expect(item.unitId, isNull);
    expect(item.unitCount, isNull);

    final entry = await db.select(db.diaryEntries).getSingle();
    expect(entry.name, 'Döner');
    expect((await db.select(db.meals).getSingle()).name, 'Porridge');

    // Neue Spalten sind nutzbar.
    final unitId = await db
        .into(db.foodUnits)
        .insert(FoodUnitsCompanion.insert(foodId: 1, name: 'Tasse', grams: 40));
    await db
        .update(db.mealItems)
        .write(
          MealItemsCompanion(unitId: Value(unitId), unitCount: const Value(2)),
        );
    expect((await db.select(db.mealItems).getSingle()).unitCount, 2);
    await db.close();

    // Danach meldet die Datei Version 2.
    final raw = sqlite3.open(file.path);
    expect(raw.userVersion, 2);
    raw.close();
  });
}
