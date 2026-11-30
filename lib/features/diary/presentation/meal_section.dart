import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../shared/format.dart';
import '../../foods/domain/nutrition.dart';

/// Eine Mahlzeit im Tagebuch mit ihren Einträgen.
/// Tippen bearbeitet einen Eintrag, nach links wischen löscht ihn.
class MealSection extends StatelessWidget {
  const MealSection({
    super.key,
    required this.title,
    required this.entries,
    required this.onAdd,
    required this.onDelete,
    required this.onEdit,
    this.onSaveAsMeal,
  });

  /// Speichert die Lebensmittel dieser Mahlzeit als eigene Mahlzeit.
  final ValueChanged<List<DiaryEntry>>? onSaveAsMeal;

  final String title;
  final List<DiaryEntry> entries;
  final VoidCallback onAdd;
  final ValueChanged<DiaryEntry> onDelete;
  final ValueChanged<DiaryEntry> onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kcal = Nutrition.sum(entries.map((e) => e.nutrition)).kcal;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(title, style: theme.textTheme.titleMedium),
            subtitle: entries.isEmpty
                ? null
                : Text('${formatWhole(kcal)} kcal'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Menü nur, wenn es Lebensmittel gibt, die man als Vorlage
                // speichern kann (Schnelleinträge haben keins).
                if (onSaveAsMeal != null &&
                    entries.any((e) => e.foodId != null))
                  PopupMenuButton<void>(
                    tooltip: '$title: Weitere Aktionen',
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        onTap: () => onSaveAsMeal!(entries),
                        child: const Text('Als eigene Mahlzeit speichern'),
                      ),
                    ],
                  ),
                IconButton.filledTonal(
                  tooltip: '$title: Eintrag hinzufügen',
                  icon: const Icon(Icons.add),
                  onPressed: onAdd,
                ),
              ],
            ),
            onTap: onAdd,
          ),
          for (final entry in entries)
            Dismissible(
              key: ValueKey(entry.id),
              onDismissed: (_) => onDelete(entry),
              background: Container(
                color: theme.colorScheme.errorContainer,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Icon(
                  Icons.delete_outline,
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
              direction: DismissDirection.endToStart,
              child: ListTile(
                dense: true,
                title: Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(describeAmount(entry)),
                trailing: Text('${formatWhole(entry.kcal)} kcal'),
                onTap: () => onEdit(entry),
              ),
            ),
        ],
      ),
    );
  }
}

/// „150 g“, „2 × Ei (100 g)“ oder „Schnelleintrag“.
String describeAmount(DiaryEntry entry) {
  final grams = entry.grams;
  final unit = entry.unitName;
  final count = entry.unitCount;
  if (grams == null) return 'Schnelleintrag';
  if (unit == null || count == null || unit == 'g' || unit == 'ml') {
    return '${formatDecimal(grams)} ${unit ?? 'g'}';
  }
  return '${formatDecimal(count)} × $unit (${formatDecimal(grams)} g)';
}
