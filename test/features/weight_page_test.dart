import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/core/providers.dart';
import 'package:tracking_app/features/weight/weight_page.dart';

import '../app_test.dart' show settle;
import 'food_and_diary_repository_test.dart' show FakeRemote;

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  testWidgets('Gewicht eintragen, Verlauf ansehen, bearbeiten und löschen', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final today = LocalDay.today();
    // Zwei ältere Messungen, damit es einen Trend gibt.
    await tester.runAsync(() async {
      await db
          .into(db.weightEntries)
          .insert(
            WeightEntriesCompanion.insert(day: today.addDays(-8), weightKg: 82),
          );
      await db
          .into(db.weightEntries)
          .insert(
            WeightEntriesCompanion.insert(day: today.addDays(-3), weightKg: 81),
          );
    });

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
    await tester.tap(find.text('Gewicht'));
    await settle(tester);

    expect(find.text('81 kg'), findsWidgets);

    // Neuer Eintrag: vorausgefüllt mit dem letzten Gewicht.
    await tester.tap(find.text('Eintragen'));
    await settle(tester);
    expect(find.widgetWithText(TextField, '81'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '81'), '80,2');
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await settle(tester);

    expect(find.text('80,2 kg'), findsWidgets);
    // Trend heute: Mittel aus Tag −3 und heute = 80,6; 7 Tage vorher (Tag −8):
    // nur 82 → Veränderung −1,4 kg.
    expect(find.text('80,6 kg'), findsOneWidget);
    expect(find.text('−1,4 kg'), findsOneWidget);

    // Bearbeiten über die Liste.
    await _scrollDown(tester);
    await settle(tester);
    await tester.tap(_row('80,2 kg'));
    await settle(tester);
    expect(find.text('Gewicht bearbeiten'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '80,2'), '80,4');
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await settle(tester);
    expect(find.text('80,4 kg'), findsWidgets);

    // Löschen mit Rückgängig-Hinweis.
    await _scrollDown(tester);
    await settle(tester);
    await tester.tap(_row('80,4 kg'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Löschen'));
    await settle(tester);
    expect(find.text('80,4 kg'), findsNothing);
    expect(find.text('Rückgängig'), findsOneWidget);

    final rows = await tester.runAsync(() => db.select(db.weightEntries).get());
    expect(rows, hasLength(2));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });

  testWidgets('Gewichtsseite passt auf ein schmales Handy', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = AppDatabase(NativeDatabase.memory());
    final today = LocalDay.today();
    await tester.runAsync(() async {
      for (var i = 0; i < 60; i += 2) {
        await db
            .into(db.weightEntries)
            .insert(
              WeightEntriesCompanion.insert(
                day: today.addDays(-i),
                weightKg: 104.6 - i * 0.07,
              ),
            );
      }
    });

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
    await tester.tap(find.text('Gewicht'));
    await settle(tester);
    for (final range in ['3 M', '1 J', 'Alle', '1 M']) {
      await tester.tap(find.text(range));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'Zeitraum $range');
    }

    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });
}

/// Die Listenzeile mit diesem Gewicht. Getippt wird in ihre Mitte, weil der
/// „Eintragen“-Knopf rechts unten die kg-Zahl verdecken kann.
Finder _row(String weight) =>
    find.ancestor(of: find.text(weight).last, matching: find.byType(ListTile));

/// Wie mit dem Finger nach oben wischen, bis die Einträge-Liste sichtbar ist.
Future<void> _scrollDown(WidgetTester tester) => tester.drag(
  find.descendant(of: find.byType(WeightPage), matching: find.byType(ListView)),
  const Offset(0, -400),
);
