import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/diary/data/diary_repository.dart';
import '../features/foods/data/food_remote_source.dart';
import '../features/foods/data/food_repository.dart';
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

final foodRepositoryProvider = Provider<FoodRepository>(
  (ref) => FoodRepository(
    ref.watch(databaseProvider),
    ref.watch(foodRemoteSourceProvider),
  ),
);

final diaryRepositoryProvider = Provider<DiaryRepository>(
  (ref) => DiaryRepository(ref.watch(databaseProvider)),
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
