import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../shared/format.dart';
import '../domain/nutrition.dart';

/// Die gewählte Menge. Ohne [unit] ist [unitCount] = [grams] in g bzw. ml.
class AmountResult {
  const AmountResult({required this.grams, this.unit, this.unitCount})
    : delete = false;

  /// Beim Bearbeiten: Der Nutzer möchte den Eintrag löschen.
  const AmountResult.delete()
    : grams = 0,
      unit = null,
      unitCount = null,
      delete = true;

  final double grams;
  final FoodUnit? unit;
  final double? unitCount;
  final bool delete;
}

/// Vorhandene Menge beim Bearbeiten (Tagebucheintrag oder Mahlzeit-
/// Bestandteil). Die Einheit wird über ihre ID oder ihren Namen gefunden.
class AmountPrefill {
  const AmountPrefill({
    required this.grams,
    this.unitId,
    this.unitName,
    this.unitCount,
  });

  /// Ein Tagebucheintrag merkt sich nur den Namen der Einheit.
  factory AmountPrefill.fromEntry(DiaryEntry entry) => AmountPrefill(
    grams: entry.grams ?? 100,
    unitName: entry.unitName,
    unitCount: entry.unitCount,
  );

  final double grams;
  final int? unitId;
  final String? unitName;
  final double? unitCount;
}

/// Fragt die Menge ab.
///
/// Neu: vorausgefüllt mit Menge und Einheit vom letzten Mal.
/// Mit [editing]: vorausgefüllt mit der bestehenden Menge, dazu ein
/// Löschen-Knopf.
Future<AmountResult?> showAmountSheet(
  BuildContext context,
  Food food, {
  AmountPrefill? editing,
}) {
  return showModalBottomSheet<AmountResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AmountSheet(food: food, editing: editing),
  );
}

class _AmountSheet extends ConsumerStatefulWidget {
  const _AmountSheet({required this.food, this.editing});

  final Food food;
  final AmountPrefill? editing;

  @override
  ConsumerState<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends ConsumerState<_AmountSheet> {
  final _amountController = TextEditingController();
  List<FoodUnit> _units = const [];

  /// null = Grundeinheit (g bzw. ml).
  FoodUnit? _unit;

  Food get food => widget.food;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _amountController.text = formatInput(editing.grams);
      _loadUnits(
        selectId: editing.unitId,
        selectName: editing.unitName,
        count: editing.unitCount,
      );
    } else {
      _amountController.text = formatInput(food.lastGrams ?? 100);
      _loadUnits(selectId: food.lastUnitId, count: food.lastUnitCount);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadUnits({
    int? selectId,
    String? selectName,
    double? count,
  }) async {
    final units = await ref.read(foodRepositoryProvider).unitsFor(food.id);
    if (!mounted) return;
    setState(() {
      _units = units;
      final match = units
          .where(
            (u) =>
                (selectId != null && u.id == selectId) ||
                (selectName != null && u.name == selectName),
          )
          .firstOrNull;
      if (match != null) {
        _unit = match;
        _amountController.text = formatInput(count ?? 1);
      }
    });
  }

  double? get _grams {
    final amount = parseDecimal(_amountController.text);
    if (amount == null || amount <= 0) return null;
    return amount * (_unit?.grams ?? 1);
  }

  void _selectUnit(FoodUnit? unit) {
    setState(() {
      _unit = unit;
      _amountController.text = unit == null ? '100' : '1';
    });
  }

  void _submit() {
    final grams = _grams;
    if (grams == null) return;
    Navigator.of(context).pop(
      AmountResult(
        grams: grams,
        unit: _unit,
        unitCount: _unit == null ? null : parseDecimal(_amountController.text),
      ),
    );
  }

  Future<void> _createUnit() async {
    final created = await showDialog<(String, double)>(
      context: context,
      builder: (_) => _NewUnitDialog(baseUnit: food.baseUnit),
    );
    if (created == null) return;
    final unit = await ref
        .read(foodRepositoryProvider)
        .addUnit(food.id, created.$1, created.$2);
    await _loadUnits(selectId: unit.id, count: 1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grams = _grams;
    final n = grams == null ? null : food.per100.forGrams(grams);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(food.name, style: theme.textTheme.titleLarge),
          if (food.brand != null)
            Text(
              food.brand!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _amountController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Menge',
                    border: OutlineInputBorder(),
                  ),
                  onTap: () => _amountController.selection = TextSelection(
                    baseOffset: 0,
                    extentOffset: _amountController.text.length,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: _unit?.id,
                  key: ValueKey('${_unit?.id}-${_units.length}'),
                  // Lange Einheiten („Pizza (390 g)“) kürzen statt überlaufen.
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Einheit',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(value: null, child: Text(food.baseUnit)),
                    for (final u in _units)
                      DropdownMenuItem(
                        value: u.id,
                        child: Text(
                          '${u.name} (${formatDecimal(u.grams)} ${food.baseUnit})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) =>
                      _selectUnit(_units.where((u) => u.id == id).firstOrNull),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Einheit anlegen'),
              onPressed: _createUnit,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            n == null
                ? 'Bitte eine Menge eingeben'
                : '${formatWhole(n.kcal)} kcal · '
                      '${formatDecimal(n.protein)} g Eiweiß · '
                      '${formatDecimal(n.carbs)} g KH · '
                      '${formatDecimal(n.fat)} g Fett',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          if (widget.editing == null)
            FilledButton(
              onPressed: grams == null ? null : _submit,
              child: const Text('Hinzufügen'),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Löschen'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    onPressed: () =>
                        Navigator.of(context).pop(const AmountResult.delete()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: grams == null ? null : _submit,
                    child: const Text('Speichern'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Neue Portionseinheit, z. B. „Scheibe“ = 45 g.
class _NewUnitDialog extends StatefulWidget {
  const _NewUnitDialog({required this.baseUnit});

  final String baseUnit;

  @override
  State<_NewUnitDialog> createState() => _NewUnitDialogState();
}

class _NewUnitDialogState extends State<_NewUnitDialog> {
  final _name = TextEditingController();
  final _grams = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _grams.dispose();
    super.dispose();
  }

  (String, double)? get _value {
    final name = _name.text.trim();
    final grams = parseDecimal(_grams.text);
    if (name.isEmpty || grams == null || grams <= 0) return null;
    return (name, grams);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Einheit anlegen'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'z. B. Scheibe, Ei, Becher',
            ),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            controller: _grams,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Entspricht',
              suffixText: widget.baseUnit,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: _value == null
              ? null
              : () => Navigator.of(context).pop(_value),
          child: const Text('Anlegen'),
        ),
      ],
    );
  }
}
