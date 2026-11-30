import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';

/// Die eine Datenbankinstanz der App. In Tests per `overrideWithValue`
/// durch eine In-Memory-Datenbank ersetzbar.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
