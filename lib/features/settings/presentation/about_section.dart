import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Öffentliche Adressen der App.
abstract final class AppLinks {
  static final privacyPolicy = Uri.parse(
    'https://adrian-gode.github.io/MacroFlame/datenschutz/',
  );
  static final openFoodFacts = Uri.parse('https://world.openfoodfacts.org');
  static final odbl = Uri.parse(
    'https://opendatacommons.org/licenses/odbl/1-0/',
  );
  static const contactEmail = 'adrian.playstore4@gmail.com';
}

/// Öffnet einen Link im Browser. In Tests ersetzbar.
final linkOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

final _appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

/// Version, Datenschutzerklärung, Kontakt und Quellenangabe für die
/// Lebensmitteldaten (Open Food Facts verlangt eine Namensnennung, ODbL).
class AboutSection extends ConsumerWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(_appVersionProvider).value;

    Future<void> open(Uri uri) async {
      final opened = await ref.read(linkOpenerProvider)(uri);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Konnte $uri nicht öffnen.')));
      }
    }

    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('Version'),
          trailing: Text(version ?? '…'),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: const Text('Datenschutzerklärung'),
          trailing: const Icon(Icons.open_in_new, size: 18),
          onTap: () => open(AppLinks.privacyPolicy),
        ),
        ListTile(
          leading: const Icon(Icons.mail_outline),
          title: const Text('Kontakt'),
          subtitle: const Text(AppLinks.contactEmail),
          onTap: () => open(
            Uri(
              scheme: 'mailto',
              path: AppLinks.contactEmail,
              query: 'subject=MacroFlame',
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.storage_outlined),
          title: const Text('Lebensmitteldaten von Open Food Facts'),
          subtitle: const Text(
            'Freie Datenbank, lizenziert unter der Open Database License '
            '(ODbL). Danke an alle, die Produkte eintragen!',
          ),
          isThreeLine: true,
          trailing: const Icon(Icons.open_in_new, size: 18),
          onTap: () => open(AppLinks.openFoodFacts),
        ),
        ListTile(
          leading: const Icon(Icons.description_outlined),
          title: const Text('Lizenzen'),
          onTap: () => showLicensePage(
            context: context,
            applicationName: 'MacroFlame',
            applicationVersion: version,
          ),
        ),
      ],
    );
  }
}
