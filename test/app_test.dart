import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tracking_app/app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  testWidgets('App startet im Tagebuch und wechselt die Tabs', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TrackingApp()));
    await tester.pumpAndSettle();

    expect(find.text('Heute'), findsOneWidget);
    expect(find.text('Mahlzeit 1'), findsOneWidget);
    expect(find.text('Mahlzeit 3'), findsOneWidget);

    await tester.tap(find.text('Gewicht'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Trendlinie'), findsOneWidget);

    await tester.tap(find.text('Tagebuch'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vorheriger Tag'));
    await tester.pumpAndSettle();
    expect(find.text('Gestern'), findsOneWidget);
  });
}
