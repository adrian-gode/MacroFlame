import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/features/diary/data/diary_repository.dart';
import 'package:tracking_app/features/foods/data/food_remote_source.dart';
import 'package:tracking_app/features/foods/data/food_repository.dart';
import 'package:tracking_app/features/meals/data/meals_repository.dart';

import 'food_and_diary_repository_test.dart' show FakeRemote, skyr;

const oats = RemoteFood(
  barcode: '4000000000010',
  name: 'Haferflocken',
  kcalPer100: 372,
  proteinPer100: 13.5,
  carbsPer100: 58.7,
  fatPer100: 7,
);

void main() {
  late AppDatabase db;
  late FoodRepository foods;
  late MealsRepository meals;
  late Food skyrFood;
  late Food oatsFood;
  late FoodUnit becher;
  const day = LocalDay(2026, 11, 30);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    foods = FoodRepository(db, FakeRemote());
    meals = MealsRepository(db);
    skyrFood = await foods.saveRemote(skyr);
    oatsFood = await foods.saveRemote(oats);
    becher = (await foods.unitsFor(skyrFood.id)).single;
  });
  tearDown(() => db.close());

  List<MealItemDraft> porridge() => [
    MealItemDraft(food: oatsFood, grams: 80),
    MealItemDraft(food: skyrFood, grams: 150, unit: becher, unitCount: 1),
  ];

  test('anlegen und mit Bestandteilen und Summe lesen', () async {
    await meals.save(name: 'Porridge', items: porridge());
    final all = await meals.watchAll().first;
    final meal = all.single;
    expect(meal.meal.name, 'Porridge');
    expect(meal.items.map((i) => i.food.name), ['Haferflocken', 'Skyr Natur']);
    expect(meal.items.last.unit?.name, 'Becher');
    expect(meal.items.last.unitCount, 1);
    // 80 g Hafer (297,6 kcal) + 150 g Skyr (94,5 kcal)
    expect(meal.total.kcal, closeTo(392.1, 0.01));
  });

  test('bearbeiten ersetzt Name und Bestandteile', () async {
    final id = await meals.save(name: 'Porridge', items: porridge());
    await meals.save(
      id: id,
      name: 'Kleines Porridge',
      items: [MealItemDraft(food: oatsFood, grams: 50)],
    );
    final meal = (await meals.watchAll().first).single;
    expect(meal.meal.name, 'Kleines Porridge');
    expect(meal.items.single.grams, 50);
    expect(await db.select(db.mealItems).get(), hasLength(1));
  });

  test('Mahlzeit ohne Bestandteile wird trotzdem gelistet', () async {
    await meals.save(name: 'Leer', items: []);
    expect((await meals.watchAll().first).single.items, isEmpty);
  });

  test('löschen entfernt auch die Bestandteile', () async {
    final id = await meals.save(name: 'Porridge', items: porridge());
    await meals.delete(id);
    expect(await meals.watchAll().first, isEmpty);
    expect(await db.select(db.mealItems).get(), isEmpty);
  });

  test('alphabetisch sortiert, Groß-/Kleinschreibung egal', () async {
    await meals.save(name: 'zuletzt', items: []);
    await meals.save(name: 'Abendbrot', items: []);
    await meals.save(name: 'mittag', items: []);
    expect((await meals.watchAll().first).map((m) => m.meal.name), [
      'Abendbrot',
      'mittag',
      'zuletzt',
    ]);
  });

  test('ins Tagebuch eintragen: ein Eintrag pro Bestandteil', () async {
    await meals.save(name: 'Porridge', items: porridge());
    final meal = (await meals.watchAll().first).single;
    final diary = DiaryRepository(db);

    await meals.logToDiary(meal, day: day, slot: 2, diary: diary);

    final entries = await diary.watchDay(day).first;
    expect(entries.map((e) => e.name), ['Haferflocken', 'Skyr Natur']);
    expect(entries.every((e) => e.slot == 2), isTrue);
    expect(entries.last.unitName, 'Becher');
    expect(entries.last.unitCount, 1);
  });

  test('gelöschte Einheit: Bestandteil bleibt in Gramm erhalten', () async {
    await meals.save(name: 'Porridge', items: porridge());
    await (db.delete(db.foodUnits)..where((u) => u.id.equals(becher.id))).go();
    final item = (await meals.watchAll().first).single.items.last;
    expect(item.unit, isNull);
    expect(item.grams, 150);
  });
}
