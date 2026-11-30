import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/local_day.dart';
import '../../../core/providers.dart';
import '../../../shared/format.dart';
import '../domain/goal_type.dart';
import '../domain/macro_calculator.dart';

/// Ziele festlegen: Gewicht, Richtung und Kalorien sind Pflicht, die Makros
/// optional. Leere Makrofelder zeigen den berechneten Wert als Vorschlag.
class GoalsPage extends ConsumerStatefulWidget {
  const GoalsPage({super.key});

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  final _weight = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  GoalType _goalType = GoalType.lose;

  /// Gewicht beim Öffnen, um nur bei Änderung einen neuen Eintrag anzulegen.
  double? _initialWeight;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final goal = ref.read(goalProvider).value;
    final weight = ref.read(latestWeightProvider).value;
    String text(double? v) => v == null ? '' : formatDecimal(v);

    _initialWeight = weight?.weightKg;
    _weight.text = text(weight?.weightKg);
    if (goal != null) {
      _goalType = goal.goalType;
      _kcal.text = text(goal.kcalTarget);
      _protein.text = text(goal.proteinTarget);
      _carbs.text = text(goal.carbsTarget);
      _fat.text = text(goal.fatTarget);
    }
  }

  @override
  void dispose() {
    for (final c in [_weight, _kcal, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _positive(TextEditingController c) {
    final v = parseDecimal(c.text);
    return v != null && v > 0 ? v : null;
  }

  /// Vorschau mit den aktuellen Eingaben, `null` solange Pflichtfelder fehlen.
  MacroTargets? get _preview {
    final weight = _positive(_weight);
    final kcal = _positive(_kcal);
    if (weight == null || kcal == null) return null;
    return calculateMacroTargets(
      kcal: kcal,
      bodyWeightKg: weight,
      goal: _goalType,
      protein: _positive(_protein),
      carbs: _positive(_carbs),
      fat: _positive(_fat),
    );
  }

  Future<void> _save() async {
    final weight = _positive(_weight);
    final kcal = _positive(_kcal);
    if (weight == null || kcal == null) return;
    setState(() => _saving = true);

    if (weight != _initialWeight) {
      final dayStart = ref.read(settingsProvider).value?.dayStartHour ?? 0;
      await ref
          .read(weightRepositoryProvider)
          .setWeight(LocalDay.today(dayStartHour: dayStart), weight);
    }
    await ref
        .read(goalsRepositoryProvider)
        .save(
          goalType: _goalType,
          kcal: kcal,
          protein: _positive(_protein),
          carbs: _positive(_carbs),
          fat: _positive(_fat),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _preview;

    return Scaffold(
      appBar: AppBar(title: const Text('Ziele')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Was ist dein Ziel?', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<GoalType>(
            segments: [
              for (final type in GoalType.values)
                ButtonSegment(value: type, label: Text(type.label)),
            ],
            selected: {_goalType},
            onSelectionChanged: (s) => setState(() => _goalType = s.first),
          ),
          const SizedBox(height: 24),
          _field(_weight, 'Aktuelles Gewicht', 'kg'),
          const SizedBox(height: 12),
          _field(_kcal, 'Kalorienziel pro Tag', 'kcal'),
          const SizedBox(height: 24),
          Text('Makros (optional)', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Leer lassen, um sie aus Gewicht und Kalorien berechnen zu lassen.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          _field(_protein, 'Eiweiß', 'g', suggestion: preview?.protein),
          const SizedBox(height: 12),
          _field(_fat, 'Fett', 'g', suggestion: preview?.fat),
          const SizedBox(height: 12),
          _field(_carbs, 'Kohlenhydrate', 'g', suggestion: preview?.carbs),
          const SizedBox(height: 16),
          if (preview != null) _PreviewCard(targets: preview),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: preview == null || _saving ? null : _save,
            child: const Text('Speichern'),
          ),
          const SizedBox(height: 16),
          Text(
            'Die berechneten Werte sind Richtwerte und keine medizinische '
            'oder ernährungswissenschaftliche Beratung.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String unit, {
    double? suggestion,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        border: const OutlineInputBorder(),
        hintText: suggestion == null
            ? null
            : 'berechnet: ${formatWhole(suggestion)}',
        floatingLabelBehavior: suggestion == null
            ? null
            : FloatingLabelBehavior.always,
      ),
      onChanged: (_) => setState(() {}),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.targets});

  final MacroTargets targets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final macroKcal =
        targets.protein * kcalPerGramProtein +
        targets.carbs * kcalPerGramCarbs +
        targets.fat * kcalPerGramFat;
    final mismatch = (macroKcal - targets.kcal).abs() > targets.kcal * 0.05;

    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Deine Tagesziele', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(
              '${formatWhole(targets.kcal)} kcal · '
              '${formatWhole(targets.protein)} g Eiweiß · '
              '${formatWhole(targets.fat)} g Fett · '
              '${formatWhole(targets.carbs)} g KH',
              style: theme.textTheme.bodyLarge,
            ),
            if (targets.exceedsCalories) ...[
              const SizedBox(height: 8),
              Text(
                'Eiweiß und Fett ergeben schon mehr als das Kalorienziel. '
                'Für Kohlenhydrate bleibt nichts übrig.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ] else if (mismatch) ...[
              const SizedBox(height: 8),
              Text(
                'Die Makros ergeben zusammen ${formatWhole(macroKcal)} kcal, '
                'nicht ${formatWhole(targets.kcal)} kcal.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
