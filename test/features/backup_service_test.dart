import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/features/backup/data/backup_service.dart';
import 'package:tracking_app/features/diary/data/diary_repository.dart';
import 'package:tracking_app/features/foods/data/food_repository.dart';
import 'package:tracking_app/features/foods/domain/nutrition.dart';
import 'package:tracking_app/features/goals/data/goals_repository.dart';
import 'package:tracking_app/features/goals/domain/goal_type.dart';
import 'package:tracking_app/features/weight/data/weight_repository.dart';

import 'food_and_diary_repository_test.dart' show FakeRemote, skyr;

const day = LocalDay(2026, 11, 30);

/// Füllt eine Datenbank mit allem, was die App speichern kann.
Future<void> fill(AppDatabase db) async {
  final foods = FoodRepository(db, FakeRemote());
  final diary = DiaryRepository(db);
  final food = await foods.saveRemote(skyr);
  final becher = (await foods.unitsFor(food.id)).single;
  await foods.addUnit(food.id, 'Löffel', 15);
  await diary.addFood(
    day: day,
    slot: 1,
    food: food,
    grams: 300,
    unit: becher,
    unitCount: 2,
  );
  await diary.addQuick(
    day: day.previous,
    slot: 0,
    name: 'Döner',
    nutrition: const Nutrition(kcal: 850, protein: 40, carbs: 80, fat: 38),
  );
  await WeightRepository(db).setWeight(day, 80.4);
  await GoalsRepository(db)
      .save(goalType: GoalType.lose, kcal: 2300, protein: 170);
  await (db.update(db.appSettings))
      .write(const AppSettingsCompanion(dayStartHour: Value(3)));
}

Map<String, dynamic> dataOf(String json) =>
    (jsonDecode(json) as Map<String, dynamic>)['data'] as Map<String, dynamic>;

void main() {
  late AppDatabase source;
  late AppDatabase target;

  // Quelle und Ziel sind bewusst zwei Datenbanken gleichzeitig.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    source = AppDatabase(NativeDatabase.memory());
    target = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  test('Export und Wiederherstellen ergeben exakt dieselben Daten', () async {
    await fill(source);
    final json = await BackupService(source).exportJson();

    // Im Ziel liegen schon andere Daten, die ersetzt werden sollen.
    await DiaryRepository(target)
        .addQuick(day: day, slot: 0, name: 'Alt', nutrition: Nutrition.zero);

    await BackupService(target).restore(json);
    final again = await BackupService(target).exportJson();
    expect(dataOf(again), dataOf(json));

    final entries = await target.select(target.diaryEntries).get();
    expect(entries.map((e) => e.name), containsAll(['Skyr Natur', 'Döner']));
    expect(entries.map((e) => e.name), isNot(contains('Alt')));
    expect(
      (await target.select(target.appSettings).getSingle()).dayStartHour,
      3,
    );
  });

  test('Zusammenfassung vor dem Wiederherstellen', () async {
    await fill(source);
    final json = await BackupService(source)
        .exportJson(now: DateTime(2026, 11, 30, 18, 5));
    final summary = BackupService(target).inspect(json);
    expect(summary.exportedAt, DateTime(2026, 11, 30, 18, 5));
    expect(summary.diaryEntries, 2);
    expect(summary.foods, 1);
    expect(summary.weightEntries, 1);
  });

  group('ungültige Dateien ändern nichts', () {
    Future<void> expectRejected(String json, String messagePart) async {
      await fill(target);
      final before = await BackupService(target).exportJson();
      await expectLater(
        BackupService(target).restore(json),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains(messagePart),
          ),
        ),
      );
      expect(dataOf(await BackupService(target).exportJson()), dataOf(before));
    }

    test('kein JSON', () => expectRejected('hallo', 'kein gültiges'));

    test('fremde JSON-Datei', () => expectRejected('{"a": 1}', 'dieser App'));

    test('Backup aus neuerer App-Version', () async {
      final json = jsonDecode(
        await BackupService(source).exportJson(),
      ) as Map<String, dynamic>;
      json['schemaVersion'] = 99;
      await expectRejected(jsonEncode(json), 'neueren App-Version');
    });

    test('beschädigter Eintrag', () async {
      await fill(source);
      final json = jsonDecode(
        await BackupService(source).exportJson(),
      ) as Map<String, dynamic>;
      ((json['data'] as Map)['diary_entries'] as List).first['kcal'] = 'viel';
      await expectRejected(jsonEncode(json), 'beschädigt');
    });
  });

  test('Backup aus Schemaversion 1 (ohne Portionen in Mahlzeiten)', () async {
    await fill(source);
    final foodId = (await source.select(source.foods).getSingle()).id;
    final mealId = await source
        .into(source.meals)
        .insert(MealsCompanion.insert(name: 'Porridge'));
    await source
        .into(source.mealItems)
        .insert(
          MealItemsCompanion.insert(mealId: mealId, foodId: foodId, grams: 80),
        );
    final json = jsonDecode(
      await BackupService(source).exportJson(),
    ) as Map<String, dynamic>;
    // So sahen Backups vor Version 2 aus.
    json['schemaVersion'] = 1;
    for (final item in (json['data'] as Map)['meal_items'] as List) {
      (item as Map)
        ..remove('unitId')
        ..remove('unitCount');
    }

    await BackupService(target).restore(jsonEncode(json));
    final item = await target.select(target.mealItems).getSingle();
    expect(item.grams, 80);
    expect(item.unitId, isNull);
  });

  test('Backup ohne Einstellungen legt Standardwerte an', () async {
    final json = jsonDecode(
      await BackupService(source).exportJson(),
    ) as Map<String, dynamic>;
    (json['data'] as Map).remove('app_settings');
    await BackupService(target).restore(jsonEncode(json));
    final settings = await target.select(target.appSettings).getSingle();
    expect(settings.id, 1);
    expect(settings.streakEnabled, isTrue);
  });
}
