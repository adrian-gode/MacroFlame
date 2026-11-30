import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../shared/format.dart';
import '../backup/presentation/backup_card.dart';
import '../goals/presentation/goals_page.dart';
import '../settings/settings_page.dart';

/// Öffnet die Ziele über allen Tabs (ohne untere Leiste).
void openGoalsPage(BuildContext context) {
  Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => const GoalsPage()));
}

void openSettingsPage(BuildContext context) {
  Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(goalProvider).value;
    final weight = ref.watch(latestWeightProvider).value;
    final targets = ref.watch(macroTargetsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Einstellungen',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => openSettingsPage(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Ziele', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  if (goal == null || targets == null)
                    const Text(
                      'Lege dein Kalorienziel fest. Eiweiß, Fett und '
                      'Kohlenhydrate kann die App daraus berechnen.',
                    )
                  else ...[
                    Text(
                      '${goal.goalType.label} · '
                      '${formatDecimal(weight!.weightKg)} kg',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _TargetRow('Kalorien', '${formatWhole(targets.kcal)} kcal'),
                    _TargetRow('Eiweiß', '${formatWhole(targets.protein)} g'),
                    _TargetRow('Fett', '${formatWhole(targets.fat)} g'),
                    _TargetRow(
                      'Kohlenhydrate',
                      '${formatWhole(targets.carbs)} g',
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () => openGoalsPage(context),
                    child: Text(
                      goal == null ? 'Ziele festlegen' : 'Ziele bearbeiten',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const BackupCard(),
          // Zusätzlich zum Zahnrad oben: gut sichtbar am Ende der Seite.
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Einstellungen'),
              subtitle: const Text('Tageswechsel, Mahlzeiten, Streak'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openSettingsPage(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
