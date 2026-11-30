import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/providers.dart';

import '../app_test.dart' show settle;
import 'food_and_diary_repository_test.dart' show FakeRemote, skyr;

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  testWidgets('gescannter Barcode öffnet den Mengen-Dialog und wird gemerkt', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final remote = FakeRemote(products: {skyr.barcode: skyr});
    var nextBarcode = skyr.barcode;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          foodRemoteSourceProvider.overrideWithValue(remote),
          // Statt Kamera: liefert sofort den gewünschten Barcode.
          barcodeScannerProvider.overrideWithValue((_) async => nextBarcode),
        ],
        child: const TrackingApp(),
      ),
    );
    await settle(tester);

    Future<void> scan() async {
      await tester.tap(find.byTooltip('Barcode scannen'));
      await settle(tester);
    }

    await tester.tap(find.byTooltip('Mahlzeit 1: Eintrag hinzufügen'));
    await settle(tester);

    // 1. Scan: online gefunden, Mengen-Dialog mit Herstellerportion.
    await scan();
    expect(find.text('Skyr Natur'), findsOneWidget);
    expect(find.text('Hinzufügen'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
    await settle(tester);
    expect(remote.lookups, [skyr.barcode]);

    // 2. Scan desselben Produkts: kommt aus der lokalen Datenbank.
    await scan();
    expect(find.widgetWithText(FilledButton, 'Hinzufügen'), findsOneWidget);
    expect(remote.lookups, hasLength(1));
    await tester.tapAt(const Offset(10, 10)); // Dialog schließen
    await settle(tester);

    // 3. Unbekannter Barcode: Hinweis mit Schnelleintrag.
    nextBarcode = '4000000099999';
    await scan();
    expect(find.textContaining('nicht gefunden'), findsOneWidget);
    expect(
      find.widgetWithText(SnackBarAction, 'Schnelleintrag'),
      findsOneWidget,
    );

    // Eintrag aus Scan 1 steht im Tagebuch.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Skyr Natur'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });
}
