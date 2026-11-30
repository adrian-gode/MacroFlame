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
import 'package:tracking_app/features/foods/domain/nutrition.dart';

import '../app_test.dart' show settle;
import 'food_and_diary_repository_test.dart' show FakeRemote;

/// Legt je einen Schnelleintrag an den Tagen `today - offset` an.
Future<void> track(AppDatabase db, Iterable<int> offsets) async {
  final diary = DiaryRepository(db);
  final today = LocalDay.today();
  for (final offset in offsets) {
    await diary.addQuick(
      day: today.addDays(-offset),
      slot: 0,
      name: 'Test',
      nutrition: const Nutrition(kcal: 100, protein: 0, carbs: 0, fat: 0),
    );
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  test('getrackte Tage: jeder Tag nur einmal', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await track(db, [0, 0, 1, 3]);
    final days = await DiaryRepository(db).watchTrackedDays().first;
    final today = LocalDay.today();
    expect(days.toSet(), {today, today.addDays(-1), today.addDays(-3)});
    expect(days, hasLength(3));
  });

  Future<AppDatabase> pumpApp(WidgetTester tester, List<int> offsets) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() => track(db, offsets));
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

  testWidgets('Streak im Tagebuch und Details beim Antippen', (tester) async {
    // Gestern bis vor 7 Tagen getrackt, heute noch nicht.
    final db = await pumpApp(tester, [1, 2, 3, 4, 5, 6, 7]);

    expect(find.byTooltip('Streak: 7 Tage'), findsOneWidget);
    await tester.tap(find.byTooltip('Streak: 7 Tage'));
    await settle(tester);

    expect(find.text('7 Tage in Folge'), findsOneWidget);
    expect(find.text('Stufe: Flamme'), findsOneWidget);
    // Erreichte Stufen sichtbar, kommende bleiben ein Geheimnis.
    expect(find.text('Funke'), findsOneWidget);
    expect(find.text('Flamme'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    for (final hidden in ['Feuer', 'Lodern', 'Inferno', 'Legende']) {
      expect(find.text(hidden), findsNothing);
    }
    expect(find.textContaining('Noch'), findsNothing);
    expect(find.text('Heute ist noch nichts eingetragen.'), findsOneWidget);

    await closeApp(tester, db);
  });

  testWidgets('App-Leiste mit Streak passt auf ein schmales Handy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // 120 Tage → dreistellige Zahl und Stufe „Inferno“.
    final db = await pumpApp(tester, List.generate(120, (i) => i));
    expect(find.byTooltip('Streak: 120 Tage'), findsOneWidget);

    // Ein älterer Tag hat das längste Datumsformat in der Titelzeile.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Vorheriger Tag'));
      await settle(tester);
    }
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Streak: 120 Tage'));
    await settle(tester);
    expect(find.text('Stufe: Inferno'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await closeApp(tester, db);
  });
}
