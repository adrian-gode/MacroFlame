import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/local_day.dart';
import '../../../shared/format.dart';

class WeightEntryResult {
  const WeightEntryResult(this.day, this.weightKg) : delete = false;

  const WeightEntryResult.delete()
    : day = const LocalDay(1970, 1, 1),
      weightKg = 0,
      delete = true;

  final LocalDay day;
  final double weightKg;
  final bool delete;
}

/// Gewicht eintragen oder (mit [editing]) ändern bzw. löschen.
/// Neue Einträge sind mit heute und dem letzten Gewicht vorausgefüllt.
Future<WeightEntryResult?> showWeightEntryDialog(
  BuildContext context, {
  required LocalDay today,
  double? lastWeight,
  WeightEntry? editing,
}) {
  return showDialog<WeightEntryResult>(
    context: context,
    builder: (_) => _WeightEntryDialog(
      today: today,
      lastWeight: lastWeight,
      editing: editing,
    ),
  );
}

class _WeightEntryDialog extends StatefulWidget {
  const _WeightEntryDialog({
    required this.today,
    required this.lastWeight,
    required this.editing,
  });

  final LocalDay today;
  final double? lastWeight;
  final WeightEntry? editing;

  @override
  State<_WeightEntryDialog> createState() => _WeightEntryDialogState();
}

class _WeightEntryDialogState extends State<_WeightEntryDialog> {
  late LocalDay _day = widget.editing?.day ?? widget.today;
  late final _weight = TextEditingController(
    text: switch (widget.editing?.weightKg ?? widget.lastWeight) {
      final double kg => formatInput(kg),
      null => '',
    },
  );

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  double? get _value {
    final v = parseDecimal(_weight.text);
    return v != null && v >= 20 && v <= 500 ? v : null;
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.toDateTime(),
      firstDate: DateTime(2000),
      lastDate: widget.today.toDateTime(),
    );
    if (picked != null) {
      setState(() => _day = LocalDay(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing != null;
    final dayLabel = _day == widget.today
        ? 'Heute'
        : DateFormat('EEE, d. MMM yyyy', 'de').format(_day.toDateTime());

    return AlertDialog(
      title: Text(editing ? 'Gewicht bearbeiten' : 'Gewicht eintragen'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _weight,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Gewicht',
              suffixText: 'kg',
            ),
            onTap: () => _weight.selection = TextSelection(
              baseOffset: 0,
              extentOffset: _weight.text.length,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(dayLabel),
            onTap: _pickDay,
          ),
        ],
      ),
      actions: [
        if (editing)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () =>
                Navigator.of(context).pop(const WeightEntryResult.delete()),
            child: const Text('Löschen'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: _value == null ? null : _submit,
          child: const Text('Speichern'),
        ),
      ],
    );
  }

  void _submit() {
    final value = _value;
    if (value == null) return;
    Navigator.of(context).pop(WeightEntryResult(_day, value));
  }
}
