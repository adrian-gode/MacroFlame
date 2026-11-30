import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/providers.dart';
import 'package:tracking_app/features/goals/presentation/goals_page.dart';

import 'features/food_and_diary_repository_test.dart' show FakeRemote;

/// Wie `pumpAndSettle`, gibt der Datenbank aber echte Zeit.
///
/// Widget-Tests laufen in simulierter Zeit, in der echte Datenbankabfragen
/// nie fertig werden. Ohne `runAsync` bliebe die App beim Ladekreisel hängen
/// und `pumpAndSettle` würde ewig warten.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  Future<AppDatabase> pumpApp(WidgetTester tester) async {
    final db = AppDatabase(NativeDatabase.memory());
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

  /// Datenbank schließen, bevor der Test endet (sonst bleiben Timer offen).
  /// `close()` wartet auf einen Timer, der in simulierter Zeit nur durch
  /// `pump` weiterläuft. Direkt `await db.close()` würde ewig hängen.
  Future<void> tearDownApp(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  }

  testWidgets('App startet im Tagebuch und wechselt die Tabs', (tester) async {
    final db = await pumpApp(tester);

    expect(find.text('Heute'), findsOneWidget);
    expect(find.text('Mahlzeit 1'), findsOneWidget);
    expect(find.text('Mahlzeit 3'), findsOneWidget);

    await tester.tap(find.text('Gewicht'));
    await settle(tester);
    expect(find.textContaining('Trendlinie'), findsOneWidget);

    await tester.tap(find.text('Tagebuch'));
    await settle(tester);
    await tester.tap(find.byTooltip('Vorheriger Tag'));
    await settle(tester);
    expect(find.text('Gestern'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('Schnelleintrag erscheint im Tagebuch und lässt sich löschen', (
    tester,
  ) async {
    final db = await pumpApp(tester);

    await tester.tap(find.byTooltip('Mahlzeit 2: Eintrag hinzufügen'));
    await settle(tester);
    await tester.tap(find.byTooltip('Schnelleintrag'));
    await settle(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Kalorien'), '850');
    await tester.enterText(find.widgetWithText(TextField, 'Eiweiß'), '40');
    await tester.enterText(
      find.widgetWithText(TextField, 'Bezeichnung (optional)'),
      'Döner',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
    await settle(tester);

    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(find.text('Döner'), findsOneWidget);
    expect(find.text('850 kcal'), findsWidgets);
    expect(find.text('40 g'), findsOneWidget);

    await tester.drag(find.text('Döner'), const Offset(-500, 0));
    await settle(tester);
    expect(find.text('Döner'), findsNothing);
    expect(find.text('Rückgängig'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('Tippen auf einen Eintrag: bearbeiten und löschen', (
    tester,
  ) async {
    final db = await pumpApp(tester);

    await tester.tap(find.byTooltip('Mahlzeit 1: Eintrag hinzufügen'));
    await settle(tester);
    await tester.tap(find.byTooltip('Schnelleintrag'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Kalorien'), '850');
    await tester.enterText(
      find.widgetWithText(TextField, 'Bezeichnung (optional)'),
      'Döner',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    // Bearbeiten: Dialog ist vorausgefüllt, neuer Wert wird übernommen.
    await tester.tap(find.text('Döner'));
    await settle(tester);
    expect(find.text('Eintrag bearbeiten'), findsOneWidget);
    expect(find.widgetWithText(TextField, '850'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Kalorien'), '700');
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await settle(tester);
    expect(find.text('700 kcal'), findsWidgets);
    expect(find.text('850 kcal'), findsNothing);

    // Löschen über den Dialog.
    await tester.tap(find.text('Döner'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Löschen'));
    await settle(tester);
    expect(find.text('Döner'), findsNothing);
    expect(find.text('Rückgängig'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('Ziele festlegen zeigt Fortschritt im Tagebuch und im Profil', (
    tester,
  ) async {
    final db = await pumpApp(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Ziele festlegen'));
    await settle(tester);
    expect(find.text('Ziele'), findsOneWidget);

    // Standard ist „Abnehmen“: Eiweiß = 80 kg × 2,0 = 160 g.
    await tester.enterText(
      find.widgetWithText(TextField, 'Aktuelles Gewicht'),
      '80',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Kalorienziel pro Tag'),
      '2600',
    );
    await settle(tester);
    expect(find.text('berechnet: 160'), findsOneWidget);

    final save = find.widgetWithText(FilledButton, 'Speichern');
    // Gezielt die Liste der Ziele-Seite scrollen: Darunter liegt noch das
    // Tagebuch, und auch Textfelder enthalten intern Scrollables.
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find
          .descendant(
            of: find.byType(GoalsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(save);
    await settle(tester);

    // Zurück im Tagebuch: Fortschritt statt „Ziele festlegen“.
    expect(
      find.textContaining(' / 2.600 kcal', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('noch 2.600'), findsOneWidget);
    expect(find.text('0 / 160 g'), findsOneWidget);

    // Bearbeiten direkt aus dem Tagebuch: Werte stehen ohne Tausenderpunkt
    // im Feld und bleiben beim Speichern unverändert (nicht 2,6 kcal).
    await tester.tap(find.byTooltip('Ziele bearbeiten'));
    await settle(tester);
    expect(find.widgetWithText(TextField, '2600'), findsOneWidget);
    await tester.scrollUntilVisible(
      save,
      200,
      scrollable: find
          .descendant(
            of: find.byType(GoalsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(save);
    await settle(tester);
    expect(find.text('noch 2.600'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await settle(tester);
    expect(find.text('Abnehmen · 80 kg'), findsOneWidget);
    expect(find.text('Ziele bearbeiten'), findsOneWidget);

    // Gewicht wurde als Eintrag für heute gespeichert.
    final weights = await tester.runAsync(
      () => db.select(db.weightEntries).get(),
    );
    expect(weights!.single.weightKg, 80);

    await tearDownApp(tester, db);
  });
}
