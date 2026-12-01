import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import 'presentation/about_section.dart';

/// App-Einstellungen. Jede Änderung wird sofort gespeichert.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  /// Tageswechsel zwischen Mitternacht und 6 Uhr; später ergibt wenig Sinn.
  static const _dayStartHours = [0, 1, 2, 3, 4, 5, 6];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final repo = ref.read(settingsRepositoryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: settings == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                const _Header('Tagebuch'),
                ListTile(
                  title: const Text('Neuer Tag beginnt um'),
                  subtitle: const Text(
                    'Einträge vor dieser Uhrzeit zählen noch zum Vortag, '
                    'z. B. ein Snack um 1 Uhr nachts.',
                  ),
                  trailing: DropdownButton<int>(
                    value: settings.dayStartHour,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final hour in _dayStartHours)
                        DropdownMenuItem(
                          value: hour,
                          child: Text(hour == 0 ? '0:00' : '$hour:00'),
                        ),
                    ],
                    onChanged: (hour) {
                      if (hour != null) repo.setDayStartHour(hour);
                    },
                  ),
                ),
                ListTile(
                  title: const Text('Mahlzeiten pro Tag'),
                  subtitle: const Text(
                    'Weitere kannst du im Tagebuch jederzeit hinzufügen.',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Weniger Mahlzeiten',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: settings.defaultMealSlots > 1
                            ? () => repo.setDefaultMealSlots(
                                settings.defaultMealSlots - 1,
                              )
                            : null,
                      ),
                      Text(
                        '${settings.defaultMealSlots}',
                        style: theme.textTheme.titleMedium,
                      ),
                      IconButton(
                        tooltip: 'Mehr Mahlzeiten',
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: settings.defaultMealSlots < 10
                            ? () => repo.setDefaultMealSlots(
                                settings.defaultMealSlots + 1,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
                const _Header('Motivation'),
                SwitchListTile(
                  title: const Text('Streak anzeigen'),
                  subtitle: const Text(
                    'Flammen-Symbol mit den Tagen in Folge im Tagebuch.',
                  ),
                  value: settings.streakEnabled,
                  onChanged: repo.setStreakEnabled,
                ),
                const _Header('Über MacroFlame'),
                const AboutSection(),
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
