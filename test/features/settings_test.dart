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
import 'package:tracking_app/features/settings/data/settings_repository.dart';

import '../app_test.dart' show settle;
import 'food_and_diary_repository_test.dart' show FakeRemote;

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  group('SettingsRepository', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('speichert alle Einstellungen', () async {
      final repo = SettingsRepository(db);
      await repo.setDayStartHour(3);
      await repo.setDefaultMealSlots(5);
      await repo.setStreakEnabled(false);
      final s = await db.select(db.appSettings).getSingle();
      expect(s.dayStartHour, 3);
      expect(s.defaultMealSlots, 5);
      expect(s.streakEnabled, isFalse);
    });

    test('lehnt ungültige Werte ab', () {
      final repo = SettingsRepository(db);
      expect(() => repo.setDayStartHour(24), throwsRangeError);
      expect(() => repo.setDefaultMealSlots(0), throwsRangeError);
    });
  });

  Future<AppDatabase> pumpApp(WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    // Ein Eintrag heute, damit die Streak sichtbar ist.
    await tester.runAsync(
      () => DiaryRepository(db).addQuick(
        day: LocalDay.today(),
        slot: 0,
        name: 'Test',
        nutrition: Nutrition.zero,
      ),
    );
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

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text('Profil'));
    await settle(tester);
    await tester.tap(find.byTooltip('Einstellungen'));
    await settle(tester);
  }

  testWidgets('Einstellungen wirken sich aufs Tagebuch aus', (tester) async {
    final db = await pumpApp(tester);
    expect(find.text('Mahlzeit 4'), findsNothing);
    expect(find.byTooltip('Streak: 1 Tag'), findsOneWidget);

    await openSettings(tester);
    await tester.tap(find.byTooltip('Mehr Mahlzeiten'));
    await settle(tester);
    expect(find.text('4'), findsOneWidget);
    await tester.tap(find.text('Streak anzeigen'));
    await settle(tester);

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('Tagebuch'));
    await settle(tester);

    expect(find.text('Mahlzeit 4'), findsOneWidget);
    expect(find.byTooltip('Streak: 1 Tag'), findsNothing);

    await closeApp(tester, db);
  });

  testWidgets('Einstellungen passen auf ein schmales Handy', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = await pumpApp(tester);
    await openSettings(tester);
    expect(find.text('Neuer Tag beginnt um'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await closeApp(tester, db);
  });
}
