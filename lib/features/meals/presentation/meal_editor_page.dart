import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../foods/domain/nutrition.dart';
import '../../foods/presentation/add_food_page.dart';
import '../../foods/presentation/amount_sheet.dart';
import '../data/meals_repository.dart';
import 'meal_item_tile.dart';

/// Öffnet den Editor für eine neue ([existing] = null) oder vorhandene
/// Mahlzeit. [initialItems] füllt eine neue Mahlzeit vor (z. B. aus dem
/// Tagebuch).
Future<void> openMealEditor(
  BuildContext context, {
  MealWithItems? existing,
  List<MealItemDraft> initialItems = const [],
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          MealEditorPage(existing: existing, initialItems: initialItems),
    ),
  );
}

class MealEditorPage extends ConsumerStatefulWidget {
  const MealEditorPage({
    super.key,
    this.existing,
    this.initialItems = const [],
  });

  final MealWithItems? existing;
  final List<MealItemDraft> initialItems;

  @override
  ConsumerState<MealEditorPage> createState() => _MealEditorPageState();
}

class _MealEditorPageState extends ConsumerState<MealEditorPage> {
  late final _name = TextEditingController(
    text: widget.existing?.meal.name ?? '',
  );
  late final List<MealItemDraft> _items = [
    ...?widget.existing?.items,
    ...widget.initialItems,
  ];
  bool _saving = false;

  bool get _isNew => widget.existing == null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _addItems() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddFoodPage.picker(
          onPicked: (item) => setState(() => _items.add(item)),
        ),
      ),
    );
  }

  Future<void> _editItem(int index) async {
    final item = _items[index];
    final result = await showAmountSheet(
      context,
      item.food,
      editing: AmountPrefill(
        grams: item.grams,
        unitId: item.unit?.id,
        unitCount: item.unitCount,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (result.delete) {
        _items.removeAt(index);
      } else {
        _items[index] = MealItemDraft(
          food: item.food,
          grams: result.grams,
          unit: result.unit,
          unitCount: result.unitCount,
        );
      }
    });
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    await ref
        .read(mealsRepositoryProvider)
        .save(id: widget.existing?.meal.id, name: name, items: _items);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mahlzeit löschen?'),
        content: Text(
          '„${widget.existing!.meal.name}“ wird gelöscht. Bereits '
          'eingetragene Einträge im Tagebuch bleiben erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(mealsRepositoryProvider).delete(widget.existing!.meal.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = Nutrition.sum(_items.map((i) => i.nutrition));
    final canSave = _name.text.trim().isNotEmpty && !_saving;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Neue Mahlzeit' : 'Mahlzeit bearbeiten'),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: 'Mahlzeit löschen',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          TextField(
            controller: _name,
            autofocus: _isNew,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'z. B. Overnight Oats',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Text(describeNutrition(total), style: theme.textTheme.bodyLarge),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in _items.indexed)
                  Dismissible(
                    key: ObjectKey(item),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => setState(() => _items.removeAt(index)),
                    background: Container(
                      color: theme.colorScheme.errorContainer,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Icon(
                        Icons.delete_outline,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                    child: MealItemTile(
                      item: item,
                      onTap: () => _editItem(index),
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('Lebensmittel hinzufügen'),
                  onTap: _addItems,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: canSave ? _save : null,
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
  }
}
