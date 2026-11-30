import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/local_day.dart';
import '../../core/providers.dart';
import '../../shared/format.dart';
import 'domain/weight_trend.dart';
import 'presentation/weight_chart.dart';
import 'presentation/weight_entry_dialog.dart';

/// Gewichtsverlauf: aktueller Stand, Diagramm mit Trend und alle Einträge.
class WeightPage extends ConsumerStatefulWidget {
  const WeightPage({super.key});

  @override
  ConsumerState<WeightPage> createState() => _WeightPageState();
}

class _WeightPageState extends ConsumerState<WeightPage> {
  WeightRange _range = WeightRange.month;

  LocalDay get _today => LocalDay.today(
    dayStartHour: ref.read(settingsProvider).value?.dayStartHour ?? 0,
  );

  Future<void> _add(List<WeightEntry> entries) async {
    final result = await showWeightEntryDialog(
      context,
      today: _today,
      lastWeight: entries.isEmpty ? null : entries.last.weightKg,
    );
    if (result == null) return;
    await ref
        .read(weightRepositoryProvider)
        .setWeight(result.day, result.weightKg);
  }

  Future<void> _edit(WeightEntry entry) async {
    final result = await showWeightEntryDialog(
      context,
      today: _today,
      editing: entry,
    );
    if (result == null || !mounted) return;
    final repo = ref.read(weightRepositoryProvider);
    if (result.delete) {
      await repo.delete(entry);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Eintrag gelöscht'),
            action: SnackBarAction(
              label: 'Rückgängig',
              onPressed: () => repo.restore(entry),
            ),
          ),
        );
      return;
    }
    await repo.updateEntry(entry, result.day, result.weightKg);
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(weightEntriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Gewicht')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Eintragen'),
        onPressed: () => _add(entries.value ?? const []),
      ),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Fehler: $error')),
        data: (list) => list.isEmpty ? _empty(context) : _content(list),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Trag dein Gewicht ein, um den Verlauf und die Trendlinie zu sehen.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _content(List<WeightEntry> list) {
    final theme = Theme.of(context);
    final points = [for (final e in list) WeightPoint(e.day, e.weightKg)];
    final trend = movingAverage(points);
    final change = trendChange(trend);
    final dateFormat = DateFormat('EEE, d. MMM yyyy', 'de');

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: 'Zuletzt gewogen',
                    value: '${formatDecimal(list.last.weightKg)} kg',
                  ),
                ),
                Expanded(
                  child: _Stat(
                    label: 'Trend',
                    value: '${formatDecimal(trend.last.weightKg)} kg',
                  ),
                ),
                Expanded(
                  child: _Stat(
                    label: '7 Tage',
                    value: change == null
                        ? '–'
                        : '${change > 0
                                  ? '+'
                                  : change < 0
                                  ? '−'
                                  : '±'}'
                              '${formatDecimal(change.abs())} kg',
                  ),
                ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
            child: Column(
              children: [
                SegmentedButton<WeightRange>(
                  segments: [
                    for (final r in WeightRange.values)
                      ButtonSegment(value: r, label: Text(r.label)),
                  ],
                  selected: {_range},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _range = s.first),
                ),
                const SizedBox(height: 16),
                WeightChart(
                  entries: points,
                  trend: trend,
                  range: _range,
                  today: _today,
                ),
                const SizedBox(height: 4),
                Text(
                  'Linie: 7-Tage-Durchschnitt · Punkte: einzelne Messungen',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
          child: Text('Einträge', style: theme.textTheme.titleMedium),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final entry in list.reversed)
                ListTile(
                  title: Text(dateFormat.format(entry.day.toDateTime())),
                  trailing: Text(
                    '${formatDecimal(entry.weightKg)} kg',
                    style: theme.textTheme.titleMedium,
                  ),
                  onTap: () => _edit(entry),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(value, style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
