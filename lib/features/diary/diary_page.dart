import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/local_day.dart';
import '../../core/providers.dart';
import '../foods/domain/nutrition.dart';
import '../foods/presentation/add_food_page.dart';
import '../foods/presentation/amount_sheet.dart';
import '../meals/data/meals_repository.dart';
import '../meals/presentation/meal_editor_page.dart';
import '../profile/profile_page.dart' show openGoalsPage;
import 'presentation/day_summary_card.dart';
import 'presentation/meal_section.dart';
import '../streak/presentation/streak_badge.dart';
import '../streak/presentation/streak_sheet.dart';
import 'presentation/quick_add_dialog.dart';

/// Das Tagebuch eines Tages: Tagessumme oben, darunter die Mahlzeiten.
class DiaryPage extends ConsumerStatefulWidget {
  const DiaryPage({super.key});

  @override
  ConsumerState<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends ConsumerState<DiaryPage> {
  /// null = heute (folgt automatisch dem Tageswechsel).
  LocalDay? _selectedDay;

  /// Zusätzlich angelegte, noch leere Mahlzeiten pro Tag.
  final Map<LocalDay, int> _extraSlots = {};

  String _dayLabel(LocalDay day, LocalDay today) {
    if (day == today) return 'Heute';
    if (day == today.previous) return 'Gestern';
    if (day == today.next) return 'Morgen';
    return DateFormat('EEE, d. MMM', 'de').format(day.toDateTime());
  }

  void _openAddFood(LocalDay day, int slot) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => AddFoodPage(day: day, slot: slot),
      ),
    );
  }

  /// Tipp auf einen Eintrag: Menge ändern oder löschen.
  /// Lebensmittel-Einträge öffnen den Mengen-Dialog, Schnelleinträge (oder
  /// Einträge, deren Lebensmittel gelöscht wurde) den Schnelleintrag-Dialog.
  Future<void> _edit(DiaryEntry entry) async {
    final diary = ref.read(diaryRepositoryProvider);
    final foodId = entry.foodId;
    final food = foodId == null
        ? null
        : await ref.read(foodRepositoryProvider).byId(foodId);
    if (!mounted) return;

    if (food != null) {
      final result = await showAmountSheet(
        context,
        food,
        editing: AmountPrefill.fromEntry(entry),
      );
      if (result == null) return;
      if (result.delete) return _delete(entry);
      await diary.updateFood(
        entry: entry,
        food: food,
        grams: result.grams,
        unit: result.unit,
        unitCount: result.unitCount,
      );
    } else {
      final result = await showQuickAddDialog(context, editing: entry);
      if (result == null) return;
      if (result.delete) return _delete(entry);
      await diary.updateQuick(
        entry: entry,
        name: result.name,
        nutrition: result.nutrition,
      );
    }
  }

  /// Übernimmt die Lebensmittel einer Mahlzeit in den Editor für eine neue
  /// eigene Mahlzeit. Schnelleinträge haben kein Lebensmittel und fallen weg.
  Future<void> _saveAsMeal(List<DiaryEntry> entries) async {
    final foods = ref.read(foodRepositoryProvider);
    final items = <MealItemDraft>[];
    for (final entry in entries) {
      final foodId = entry.foodId;
      final grams = entry.grams;
      if (foodId == null || grams == null) continue;
      final food = await foods.byId(foodId);
      if (food == null) continue;
      // Der Eintrag kennt nur den Namen der Einheit.
      final unit = (await foods.unitsFor(foodId))
          .where((u) => u.name == entry.unitName)
          .firstOrNull;
      items.add(
        MealItemDraft(
          food: food,
          grams: grams,
          unit: unit,
          unitCount: unit == null ? null : entry.unitCount,
        ),
      );
    }
    if (!mounted || items.isEmpty) return;
    await openMealEditor(context, initialItems: items);
  }

  void _delete(DiaryEntry entry) {
    final repo = ref.read(diaryRepositoryProvider);
    repo.delete(entry);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('„${entry.name}“ gelöscht'),
          action: SnackBarAction(
            label: 'Rückgängig',
            onPressed: () => repo.restore(entry),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    final today = LocalDay.today(dayStartHour: settings?.dayStartHour ?? 0);
    final day = _selectedDay ?? today;
    final entries = ref.watch(diaryEntriesProvider(day));
    final targets = ref.watch(macroTargetsProvider);
    final streak = ref.watch(streakProvider);

    void selectDay(LocalDay d) =>
        setState(() => _selectedDay = d == today ? null : d);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Kompakte Pfeile und ein Datum, das sich bei Platzmangel kürzt:
            // Auf schmalen Handys teilt sich die Zeile den Platz mit der
            // Streak.
            IconButton(
              tooltip: 'Vorheriger Tag',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_left),
              onPressed: () => selectDay(day.previous),
            ),
            Flexible(
              child: Text(
                _dayLabel(day, today),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: 'Nächster Tag',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_right),
              onPressed: () => selectDay(day.next),
            ),
          ],
        ),
        actions: [
          if (streak != null)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: StreakBadge(
                streak: streak,
                onTap: () => showStreakSheet(context, streak),
              ),
            ),
        ],
      ),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Fehler: $error')),
        data: (list) {
          final usedSlots = list.isEmpty
              ? 0
              : list.map((e) => e.slot).reduce(max) + 1;
          final slotCount = max(
            (settings?.defaultMealSlots ?? 3) + (_extraSlots[day] ?? 0),
            usedSlots,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            children: [
              DaySummaryCard(
                total: Nutrition.sum(list.map((e) => e.nutrition)),
                targets: targets,
                onSetGoals: () => openGoalsPage(context),
              ),
              for (var slot = 0; slot < slotCount; slot++)
                MealSection(
                  title: 'Mahlzeit ${slot + 1}',
                  entries: list.where((e) => e.slot == slot).toList(),
                  onAdd: () => _openAddFood(day, slot),
                  onDelete: _delete,
                  onEdit: _edit,
                  onSaveAsMeal: _saveAsMeal,
                ),
              Center(
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Mahlzeit hinzufügen'),
                  onPressed: () => setState(
                    () => _extraSlots[day] =
                        slotCount - (settings?.defaultMealSlots ?? 3) + 1,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
