import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/providers.dart';
import 'package:tracking_app/features/foods/data/food_remote_source.dart';
import 'package:tracking_app/features/foods/data/food_repository.dart';
import 'package:tracking_app/features/foods/presentation/amount_sheet.dart';

import '../app_test.dart' show settle;
import 'food_and_diary_repository_test.dart' show FakeRemote;

void main() {
  testWidgets('lange Einheit läuft auf schmalem Handy nicht über', (
    tester,
  ) async {
    // Schmales Handy (360 dp breit), wie viele Android-Geräte.
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = AppDatabase(NativeDatabase.memory());
    late Food food;
    await tester.runAsync(() async {
      food = await FoodRepository(db, FakeRemote()).saveRemote(
        const RemoteFood(
          barcode: '4001724000000',
          name: 'Die Ofenfrische Salami',
          brand: 'Dr. Oetker',
          kcalPer100: 235,
          proteinPer100: 9.7,
          carbsPer100: 26,
          fatPer100: 9.8,
          servingGrams: 390,
          servingLabel: '1 Pizza (390 g)',
        ),
      );
      // Last-used-Einheit setzen, damit sie im geschlossenen Feld steht.
      final unit = (await db.select(db.foodUnits).get()).single;
      food = food.copyWith(lastUnitId: Value(unit.id));
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showAmountSheet(context, food),
                  child: const Text('öffnen'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await settle(tester);

    // Ein Überlauf würde als Fehler gemeldet und den Test scheitern lassen.
    expect(find.textContaining('Pizza'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });
}
