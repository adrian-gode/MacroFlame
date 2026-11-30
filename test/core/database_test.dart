import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/local_day.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> insertEgg() => db
      .into(db.foods)
      .insert(
        FoodsCompanion.insert(
          name: 'Ei',
          source: FoodSource.builtin,
          kcalPer100: 143,
          proteinPer100: 12.6,
          carbsPer100: 0.7,
          fatPer100: 9.9,
        ),
      );

  test('legt beim Öffnen Standard-Einstellungen an', () async {
    final settings = await db.select(db.appSettings).getSingle();
    expect(settings.dayStartHour, 0);
    expect(settings.defaultMealSlots, 3);
    expect(settings.streakEnabled, isTrue);
  });

  test('speichert Tage als LocalDay', () async {
    const day = LocalDay(2026, 11, 30);
    await db
        .into(db.diaryEntries)
        .insert(
          DiaryEntriesCompanion.insert(
            day: day,
            slot: 0,
            name: 'Schnelleintrag',
            kcal: 500,
            protein: 30,
            carbs: 50,
            fat: 15,
          ),
        );
    final entry = await db.select(db.diaryEntries).getSingle();
    expect(entry.day, day);
  });

  test('Portionseinheiten werden mit dem Lebensmittel gelöscht', () async {
    final eggId = await insertEgg();
    await db
        .into(db.foodUnits)
        .insert(
          FoodUnitsCompanion.insert(foodId: eggId, name: 'Ei', grams: 50),
        );
    await (db.delete(db.foods)..where((f) => f.id.equals(eggId))).go();
    expect(await db.select(db.foodUnits).get(), isEmpty);
  });

  test('Tagebucheintrag bleibt, wenn das Lebensmittel gelöscht wird', () async {
    final eggId = await insertEgg();
    await db
        .into(db.diaryEntries)
        .insert(
          DiaryEntriesCompanion.insert(
            day: const LocalDay(2026, 11, 30),
            slot: 0,
            foodId: Value(eggId),
            name: 'Ei',
            grams: const Value(100),
            kcal: 143,
            protein: 12.6,
            carbs: 0.7,
            fat: 9.9,
          ),
        );
    await (db.delete(db.foods)..where((f) => f.id.equals(eggId))).go();
    final entry = await db.select(db.diaryEntries).getSingle();
    expect(entry.foodId, isNull);
    expect(entry.kcal, 143);
  });

  test('höchstens ein Gewicht pro Tag', () async {
    const day = LocalDay(2026, 11, 30);
    await db
        .into(db.weightEntries)
        .insert(WeightEntriesCompanion.insert(day: day, weightKg: 80.4));
    await db
        .into(db.weightEntries)
        .insert(
          WeightEntriesCompanion.insert(day: day, weightKg: 80.1),
          onConflict: DoUpdate(
            (_) => const WeightEntriesCompanion(weightKg: Value(80.1)),
            target: [db.weightEntries.day],
          ),
        );
    final entries = await db.select(db.weightEntries).get();
    expect(entries, hasLength(1));
    expect(entries.single.weightKg, 80.1);
  });
}
