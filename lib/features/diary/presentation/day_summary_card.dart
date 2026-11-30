import 'package:material_ui/material_ui.dart';

import '../../../shared/format.dart';
import '../../foods/domain/nutrition.dart';
import '../../goals/domain/macro_calculator.dart';

/// Tagessumme oben im Tagebuch.
///
/// Mit Zielen: Fortschrittsbalken und „noch übrig“. Bewusst neutral, ohne
/// Bewertung oder Warnfarben: Über dem Ziel steht einfach „über Ziel“.
class DaySummaryCard extends StatelessWidget {
  const DaySummaryCard({
    super.key,
    required this.total,
    required this.targets,
    required this.onSetGoals,
  });

  final Nutrition total;
  final MacroTargets? targets;
  final VoidCallback onSetGoals;

  @override
  Widget build(BuildContext context) {
    final t = targets;
    if (t == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: _withoutGoals(context),
        ),
      );
    }
    // Mit Zielen: Die ganze Karte öffnet die Ziele zum Bearbeiten, dazu ein
    // kleines Stift-Symbol als sichtbarer Hinweis.
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSetGoals,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: _withGoals(context, t),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: 'Ziele bearbeiten',
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined),
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                onPressed: onSetGoals,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _withoutGoals(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          '${formatWhole(total.kcal)} kcal',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _MacroTotal(label: 'Eiweiß', grams: total.protein),
            _MacroTotal(label: 'Kohlenhydrate', grams: total.carbs),
            _MacroTotal(label: 'Fett', grams: total.fat),
          ],
        ),
        TextButton(onPressed: onSetGoals, child: const Text('Ziele festlegen')),
      ],
    );
  }

  Widget _withGoals(BuildContext context, MacroTargets t) {
    final theme = Theme.of(context);
    final remaining = t.kcal - total.kcal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Wrap statt Row: Ist das Handy zu schmal, rutscht „noch …“ in die
        // nächste Zeile, statt über den Rand zu laufen. Rechts Platz für
        // das Stift-Symbol lassen.
        Padding(
          padding: const EdgeInsets.only(right: 28),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 8,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: formatWhole(total.kcal),
                      style: theme.textTheme.headlineMedium,
                    ),
                    TextSpan(
                      text: ' / ${formatWhole(t.kcal)} kcal',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  remaining >= 0
                      ? 'noch ${formatWhole(remaining)}'
                      : '${formatWhole(-remaining)} über Ziel',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _Bar(value: total.kcal, target: t.kcal, height: 10),
        const SizedBox(height: 16),
        Row(
          children: [
            _MacroProgress(
              label: 'Eiweiß',
              value: total.protein,
              target: t.protein,
            ),
            const SizedBox(width: 12),
            _MacroProgress(label: 'KH', value: total.carbs, target: t.carbs),
            const SizedBox(width: 12),
            _MacroProgress(label: 'Fett', value: total.fat, target: t.fat),
          ],
        ),
      ],
    );
  }
}

class _MacroProgress extends StatelessWidget {
  const _MacroProgress({
    required this.label,
    required this.value,
    required this.target,
  });

  final String label;
  final double value;
  final double target;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 4),
          _Bar(value: value, target: target, height: 6),
          const SizedBox(height: 4),
          Text(
            '${formatWhole(value)} / ${formatWhole(target)} g',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.target, required this.height});

  final double value;
  final double target;
  final double height;

  @override
  Widget build(BuildContext context) {
    final progress = target <= 0 ? 0.0 : (value / target).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: height,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
    );
  }
}

class _MacroTotal extends StatelessWidget {
  const _MacroTotal({required this.label, required this.grams});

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
