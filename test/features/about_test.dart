import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tracking_app/features/settings/presentation/about_section.dart';

void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'MacroFlame',
      packageName: 'io.github.adriangode.macroflame',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  Future<List<Uri>> pumpAbout(WidgetTester tester) async {
    final opened = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          linkOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AboutSection())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('zeigt Version, Quellenangabe und öffnet die Links', (
    tester,
  ) async {
    final opened = await pumpAbout(tester);

    expect(find.text('0.1.0 (1)'), findsOneWidget);
    expect(find.textContaining('Open Database License'), findsOneWidget);

    await tester.tap(find.text('Datenschutzerklärung'));
    await tester.tap(find.text('Lebensmitteldaten von Open Food Facts'));
    await tester.tap(find.text('Kontakt'));
    await tester.pumpAndSettle();

    expect(opened, [
      AppLinks.privacyPolicy,
      AppLinks.openFoodFacts,
      Uri.parse('mailto:adrian.playstore4@gmail.com?subject=MacroFlame'),
    ]);
  });

  testWidgets('Link lässt sich nicht öffnen: Hinweis statt Absturz', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [linkOpenerProvider.overrideWithValue((_) async => false)],
        child: const MaterialApp(home: Scaffold(body: AboutSection())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Datenschutzerklärung'));
    await tester.pumpAndSettle();
    expect(find.textContaining('nicht öffnen'), findsOneWidget);
  });

  test('Datenschutz-Adresse zeigt auf GitHub Pages', () {
    expect(
      AppLinks.privacyPolicy.toString(),
      'https://adrian-gode.github.io/MacroFlame/datenschutz/',
    );
  });
}
