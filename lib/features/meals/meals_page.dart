import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import 'presentation/meal_editor_page.dart';
import 'presentation/meal_item_tile.dart';

/// Eigene Mahlzeiten als Vorlagen. Eingetragen werden sie über das „+“ im
/// Tagebuch, dort stehen sie unter „Meine Mahlzeiten“.
class MealsPage extends ConsumerWidget {
  const MealsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(mealsProvider);
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);

    return Scaffold(
      appBar: AppBar(title: const Text('Mahlzeiten')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Neue Mahlzeit'),
        onPressed: () => openMealEditor(context),
      ),
      body: meals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Fehler: $error')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Lege Mahlzeiten an, die du oft isst, z. B. dein '
                  'Frühstück. Im Tagebuch trägst du sie dann mit einem Tipp '
                  'ein.\n\nTipp: Im Tagebuch kannst du auch eine Mahlzeit '
                  'über das Menü (⋮) als Vorlage speichern.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
            children: [
              for (final meal in list)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    title: Text(meal.meal.name),
                    subtitle: Text(
                      meal.items.isEmpty
                          ? 'Noch keine Lebensmittel'
                          : '${meal.items.map((i) => i.food.name).join(', ')}'
                                '\n${describeNutrition(meal.total)}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    isThreeLine: meal.items.isNotEmpty,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openMealEditor(context, existing: meal),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
