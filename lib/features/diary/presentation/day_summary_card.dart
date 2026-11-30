import 'package:material_ui/material_ui.dart';

import '../../../shared/format.dart';
import '../../foods/domain/nutrition.dart';

/// Tagessumme oben im Tagebuch. Fortschrittsbalken zu den Zielen folgen,
/// sobald man Ziele festlegen kann.
class DaySummaryCard extends StatelessWidget {
  const DaySummaryCard({super.key, required this.total});

  final Nutrition total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          children: [
            Text(
              '${formatWhole(total.kcal)} kcal',
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Macro(label: 'Eiweiß', grams: total.protein),
                _Macro(label: 'Kohlenhydrate', grams: total.carbs),
                _Macro(label: 'Fett', grams: total.fat),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  const _Macro({required this.label, required this.grams});

  final String label;
  final double grams;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text('${formatWhole(grams)} g', style: theme.textTheme.titleMedium),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
