import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/core/providers.dart';
import 'package:tracking_app/features/diary/data/diary_repository.dart';
import 'package:tracking_app/features/foods/data/food_repository.dart';
import 'package:tracking_app/features/meals/data/meals_repository.dart';

import '../app_test.dart' show settle;
import 'food_and_diary_repository_test.dart' show FakeRemote, skyr;
import 'meals_repository_test.dart' show oats;

/// Haferflocken (80 g) und Skyr (1 Becher) heute in Mahlzeit 1 eingetragen.
Future<void> seedBreakfast(AppDatabase db) async {
  final foods = FoodRepository(db, FakeRemote());
  final diary = DiaryRepository(db);
  final oatsFood = await foods.saveRemote(oats);
  final skyrFood = await foods.saveRemote(skyr);
  final becher = (await foods.unitsFor(skyrFood.id)).single;
  final today = LocalDay.today();
  await diary.addFood(day: today, slot: 0, food: oatsFood, grams: 80);
  await diary.addFood(
    day: today,
    slot: 0,
    food: skyrFood,
    grams: 150,
    unit: becher,
    unitCount: 1,
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  Future<AppDatabase> pumpApp(
    WidgetTester tester, {
    Future<void> Function(AppDatabase db)? seed,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    if (seed != null) await tester.runAsync(() => seed(db));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          foodRemoteSourceProvider.overrideWithValue(FakeRemote()),
        ],
        child: const TrackingApp(),
      ),
    );
    await settle(tester);
    return db;
  }

  Future<void> closeApp(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  }

  Future<List<MealWithItems>> mealsIn(
    WidgetTester tester,
    AppDatabase db,
  ) async =>
      (await tester.runAsync(() => MealsRepository(db).watchAll().first))!;

  testWidgets('Mahlzeit im Mahlzeiten-Tab anlegen', (tester) async {
    final db = await pumpApp(tester, seed: seedBreakfast);

    await tester.tap(find.text('Mahlzeiten'));
    await settle(tester);
    await tester.tap(find.text('Neue Mahlzeit'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Porridge');

    // Lebensmittel über die bekannte Suche auswählen.
    await tester.tap(find.text('Lebensmittel hinzufügen'));
    await settle(tester);
    expect(find.byTooltip('Schnelleintrag'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Haferflocken'),
        matching: find.byTooltip('Wie zuletzt eintragen'),
      ),
    );
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(find.text('Haferflocken'), findsOneWidget);
    expect(find.text('80 g'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await settle(tester);

    expect(find.text('Porridge'), findsOneWidget);
    final meals = await mealsIn(tester, db);
    expect(meals.single.items.single.grams, 80);

    await closeApp(tester, db);
  });

  testWidgets('Tagebuch-Mahlzeit als Vorlage speichern und wieder eintragen', (
    tester,
  ) async {
    final db = await pumpApp(tester, seed: seedBreakfast);

    // Speichern über das Menü der Mahlzeit.
    await tester.tap(find.byTooltip('Mahlzeit 1: Weitere Aktionen'));
    await settle(tester);
    await tester.tap(find.text('Als eigene Mahlzeit speichern'));
    await settle(tester);
    expect(find.text('Neue Mahlzeit'), findsOneWidget);
    expect(find.text('1 × Becher (150 g)'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Frühstück');
    // Neu zeichnen lassen: Erst dann ist „Speichern“ mit Namen aktiv.
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await settle(tester);

    final meals = await mealsIn(tester, db);
    expect(meals.single.meal.name, 'Frühstück');
    expect(meals.single.items, hasLength(2));
    expect(meals.single.items.last.unit?.name, 'Becher');

    // In Mahlzeit 2 mit einem Tipp eintragen.
    await tester.tap(find.byTooltip('Mahlzeit 2: Eintrag hinzufügen'));
    await settle(tester);
    expect(find.text('Meine Mahlzeiten'), findsOneWidget);
    await tester.tap(find.byTooltip('Frühstück eintragen'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final entries = await tester.runAsync(
      () => DiaryRepository(db).watchDay(LocalDay.today()).first,
    );
    expect(entries!.where((e) => e.slot == 1).map((e) => e.name), [
      'Haferflocken',
      'Skyr Natur',
    ]);

    await closeApp(tester, db);
  });

  testWidgets('Mahlzeiten passen auf ein schmales Handy', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = await pumpApp(
      tester,
      seed: (db) async {
        await seedBreakfast(db);
        final repo = MealsRepository(db);
        final foods = await db.select(db.foods).get();
        await repo.save(
          name: 'Ein sehr langer Name für eine Mahlzeit mit vielen Zutaten',
          items: [for (final f in foods) MealItemDraft(food: f, grams: 125)],
        );
      },
    );
    // Tagebuch-Kopfzeile mit Menü und Plus.
    expect(find.byTooltip('Mahlzeit 1: Weitere Aktionen'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Mahlzeiten'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Ein sehr langer Name'));
    await settle(tester);
    expect(find.text('Mahlzeit bearbeiten'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await closeApp(tester, db);
  });
}
