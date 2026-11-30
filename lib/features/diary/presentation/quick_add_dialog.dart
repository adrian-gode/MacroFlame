import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../shared/format.dart';
import '../../foods/domain/nutrition.dart';

class QuickAddResult {
  const QuickAddResult({required this.name, required this.nutrition})
    : delete = false;

  /// Beim Bearbeiten: Der Nutzer möchte den Eintrag löschen.
  const QuickAddResult.delete()
    : name = '',
      nutrition = Nutrition.zero,
      delete = true;

  final String name;
  final Nutrition nutrition;
  final bool delete;
}

/// Schnelleintrag: nur Kalorien (Pflicht) und optional Makros,
/// z. B. für ein Essen im Restaurant. Mit [editing] vorausgefüllt und mit
/// Löschen-Knopf.
Future<QuickAddResult?> showQuickAddDialog(
  BuildContext context, {
  DiaryEntry? editing,
}) {
  return showDialog<QuickAddResult>(
    context: context,
    builder: (_) => _QuickAddDialog(editing: editing),
  );
}

class _QuickAddDialog extends StatefulWidget {
  const _QuickAddDialog({this.editing});

  final DiaryEntry? editing;

  @override
  State<_QuickAddDialog> createState() => _QuickAddDialogState();
}

class _QuickAddDialogState extends State<_QuickAddDialog> {
  late final _name = TextEditingController(text: widget.editing?.name);
  late final _kcal = _prefilled(widget.editing?.kcal);
  late final _protein = _prefilled(widget.editing?.protein);
  late final _carbs = _prefilled(widget.editing?.carbs);
  late final _fat = _prefilled(widget.editing?.fat);

  static TextEditingController _prefilled(double? value) =>
      TextEditingController(
        text: value == null || value == 0 ? '' : formatDecimal(value),
      );

  @override
  void dispose() {
    for (final c in [_name, _kcal, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  double? get _kcalValue {
    final v = parseDecimal(_kcal.text);
    return v != null && v > 0 ? v : null;
  }

  void _submit() {
    final kcal = _kcalValue;
    if (kcal == null) return;
    final name = _name.text.trim();
    Navigator.of(context).pop(
      QuickAddResult(
        name: name.isEmpty ? 'Schnelleintrag' : name,
        nutrition: Nutrition(
          kcal: kcal,
          protein: parseDecimal(_protein.text) ?? 0,
          carbs: parseDecimal(_carbs.text) ?? 0,
          fat: parseDecimal(_fat.text) ?? 0,
        ),
      ),
    );
  }

  Widget _number(
    TextEditingController c,
    String label,
    String suffix, {
    bool autofocus = false,
  }) {
    return TextField(
      controller: c,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: suffix),
      onChanged: (_) => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing != null;
    return AlertDialog(
      title: Text(editing ? 'Eintrag bearbeiten' : 'Schnelleintrag'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _number(_kcal, 'Kalorien', 'kcal', autofocus: true),
            Row(
              children: [
                Expanded(child: _number(_protein, 'Eiweiß', 'g')),
                const SizedBox(width: 8),
                Expanded(child: _number(_carbs, 'KH', 'g')),
                const SizedBox(width: 8),
                Expanded(child: _number(_fat, 'Fett', 'g')),
              ],
            ),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Bezeichnung (optional)',
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        if (editing)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () =>
                Navigator.of(context).pop(const QuickAddResult.delete()),
            child: const Text('Löschen'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: _kcalValue == null ? null : _submit,
          child: Text(editing ? 'Speichern' : 'Hinzufügen'),
        ),
      ],
    );
  }
}
