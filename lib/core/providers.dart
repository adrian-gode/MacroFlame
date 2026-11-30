import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show BuildContext;

import '../features/backup/data/backup_files.dart';
import '../features/backup/data/backup_service.dart';
import '../features/diary/data/diary_repository.dart';
import '../features/foods/data/food_remote_source.dart';
import '../features/foods/data/food_repository.dart';
import '../features/foods/presentation/barcode_scanner_page.dart';
import '../features/goals/data/goals_repository.dart';
import '../features/goals/domain/macro_calculator.dart';
import '../features/meals/data/meals_repository.dart';
import '../features/settings/data/settings_repository.dart';
import '../features/streak/domain/streak_calculator.dart';
import '../features/weight/data/weight_repository.dart';
import 'database/app_database.dart';
import 'local_day.dart';

/// Die eine Datenbankinstanz der App. In Tests per `overrideWithValue`
/// durch eine In-Memory-Datenbank ersetzbar.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final foodRemoteSourceProvider = Provider<FoodRemoteSource>(
  (ref) => OpenFoodFactsSource(),
);

/// Öffnet die Kamera und liefert einen Barcode. In Tests ersetzbar, weil
/// es dort keine Kamera gibt.
final barcodeScannerProvider =
    Provider<Future<String?> Function(BuildContext context)>(
      (ref) => scanBarcode,
    );

final foodRepositoryProvider = Provider<FoodRepository>(
  (ref) => FoodRepository(
    ref.watch(databaseProvider),
    ref.watch(foodRemoteSourceProvider),
  ),
);

final diaryRepositoryProvider = Provider<DiaryRepository>(
  (ref) => DiaryRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final settingsProvider = StreamProvider<AppSetting>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.appSettings).watchSingle();
});

final diaryEntriesProvider = StreamProvider.autoDispose
    .family<List<DiaryEntry>, LocalDay>(
      (ref, day) => ref.watch(diaryRepositoryProvider).watchDay(day),
    );

final recentFoodsProvider = StreamProvider.autoDispose<List<Food>>(
  (ref) => ref.watch(foodRepositoryProvider).watchRecent(),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

/// Teilen und Dateiauswahl fürs Backup; in Tests ersetzbar.
final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const PlatformBackupFiles(),
);

final mealsRepositoryProvider = Provider<MealsRepository>(
  (ref) => MealsRepository(ref.watch(databaseProvider)),
);

final mealsProvider = StreamProvider<List<MealWithItems>>(
  (ref) => ref.watch(mealsRepositoryProvider).watchAll(),
);

final goalsRepositoryProvider = Provider<GoalsRepository>(
  (ref) => GoalsRepository(ref.watch(databaseProvider)),
);

final weightRepositoryProvider = Provider<WeightRepository>(
  (ref) => WeightRepository(ref.watch(databaseProvider)),
);

final goalProvider = StreamProvider<Goal?>(
  (ref) => ref.watch(goalsRepositoryProvider).watch(),
);

final latestWeightProvider = StreamProvider<WeightEntry?>(
  (ref) => ref.watch(weightRepositoryProvider).watchLatest(),
);

final trackedDaysProvider = StreamProvider<List<LocalDay>>(
  (ref) => ref.watch(diaryRepositoryProvider).watchTrackedDays(),
);

/// Die aktuelle Streak. `null`, solange die Daten laden oder die Streak in
/// den Einstellungen ausgeschaltet ist.
final streakProvider = Provider<StreakInfo?>((ref) {
  final settings = ref.watch(settingsProvider).value;
  final days = ref.watch(trackedDaysProvider).value;
  if (settings == null || days == null || !settings.streakEnabled) {
    return null;
  }
  return calculateStreak(
    days,
    LocalDay.today(dayStartHour: settings.dayStartHour),
  );
});

final weightEntriesProvider = StreamProvider.autoDispose<List<WeightEntry>>(
  (ref) => ref.watch(weightRepositoryProvider).watchAll(),
);

/// Die Tagesziele, berechnet aus den gespeicherten Zielen und dem zuletzt
/// eingetragenen Gewicht. `null`, solange eins von beiden fehlt.
final macroTargetsProvider = Provider<MacroTargets?>((ref) {
  final goal = ref.watch(goalProvider).value;
  final weight = ref.watch(latestWeightProvider).value;
  if (goal == null || weight == null) return null;
  return calculateMacroTargets(
    kcal: goal.kcalTarget,
    bodyWeightKg: weight.weightKg,
    goal: goal.goalType,
    protein: goal.proteinTarget,
    carbs: goal.carbsTarget,
    fat: goal.fatTarget,
  );
});
