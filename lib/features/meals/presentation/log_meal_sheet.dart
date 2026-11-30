import 'package:material_ui/material_ui.dart';

import '../data/meals_repository.dart';
import 'meal_item_tile.dart';

/// Vorschau einer eigenen Mahlzeit vor dem Eintragen.
/// Liefert `true`, wenn der Nutzer „Eintragen“ tippt.
Future<bool?> showLogMealSheet(BuildContext context, MealWithItems meal) {
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(meal.meal.name, style: theme.textTheme.titleLarge),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  describeNutrition(meal.total),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final item in meal.items) MealItemTile(item: item),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Text(
                  'Jedes Lebensmittel wird einzeln eingetragen. Mengen kannst '
                  'du danach im Tagebuch anpassen, die Vorlage bleibt gleich.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Eintragen'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
