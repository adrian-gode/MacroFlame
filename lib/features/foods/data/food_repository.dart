import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import 'food_remote_source.dart';

/// Zugriff auf Lebensmittel: lokal gespeicherte und Online-Suche.
class FoodRepository {
  FoodRepository(this._db, this._remote);

  final AppDatabase _db;
  final FoodRemoteSource _remote;

  /// Zuletzt benutzte Lebensmittel, neueste zuerst.
  Stream<List<Food>> watchRecent({int limit = 30}) {
    final query = _db.select(_db.foods)
      ..where((f) => f.lastUsedAt.isNotNull())
      ..orderBy([(f) => OrderingTerm.desc(f.lastUsedAt)])
      ..limit(limit);
    return query.watch();
  }

  /// Sucht in den gespeicherten Lebensmitteln. Jedes Wort der Suche muss im
  /// Namen oder in der Marke vorkommen, Groß-/Kleinschreibung egal;
  /// häufig benutzte stehen oben.
  ///
  /// Gefiltert wird in Dart statt in SQL, weil SQLites `lower()` keine
  /// Umlaute kennt („Ä“ ≠ „ä“). Bei einigen hundert gespeicherten
  /// Lebensmitteln ist das schnell genug.
  Future<List<Food>> searchLocal(String query, {int limit = 30}) async {
    final words = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final all =
        await (_db.select(_db.foods)..orderBy([
              (f) => OrderingTerm.desc(f.useCount),
              (f) => OrderingTerm.asc(f.name),
            ]))
            .get();
    return all
        .where((f) {
          final text = '${f.name} ${f.brand ?? ''}'.toLowerCase();
          return words.every(text.contains);
        })
        .take(limit)
        .toList();
  }

  Future<List<RemoteSearchHit>> searchRemote(String query) =>
      _remote.search(query);

  Future<RemoteFood?> findRemoteByBarcode(String barcode) =>
      _remote.findByBarcode(barcode);

  Future<Food?> findByBarcode(String barcode) => (_db.select(
    _db.foods,
  )..where((f) => f.barcode.equals(barcode))).getSingleOrNull();

  /// Speichert ein Online-Produkt lokal (oder aktualisiert es) und legt seine
  /// Herstellerportion als Einheit an.
  Future<Food> saveRemote(RemoteFood remote) {
    return _db.transaction(() async {
      final values = FoodsCompanion(
        name: Value(remote.name),
        brand: Value(remote.brand),
        barcode: Value(remote.barcode),
        source: const Value(FoodSource.openFoodFacts),
        isLiquid: Value(remote.isLiquid),
        kcalPer100: Value(remote.kcalPer100),
        proteinPer100: Value(remote.proteinPer100),
        carbsPer100: Value(remote.carbsPer100),
        fatPer100: Value(remote.fatPer100),
      );

      final existing = await findByBarcode(remote.barcode);
      if (existing != null) {
        await (_db.update(
          _db.foods,
        )..where((f) => f.id.equals(existing.id))).write(values);
        return (await byId(existing.id))!;
      }

      final id = await _db.into(_db.foods).insert(values);
      final grams = remote.servingGrams;
      // „Portion = 100 g“ bringt nichts, 100 g ist ohnehin der Standard.
      if (grams != null && grams != 100) {
        await _db
            .into(_db.foodUnits)
            .insert(
              FoodUnitsCompanion.insert(
                foodId: id,
                name: _servingName(remote.servingLabel),
                grams: grams,
              ),
            );
      }
      return (await byId(id))!;
    });
  }

  Future<List<FoodUnit>> unitsFor(int foodId) =>
      (_db.select(_db.foodUnits)
            ..where((u) => u.foodId.equals(foodId))
            ..orderBy([(u) => OrderingTerm.asc(u.grams)]))
          .get();

  Future<FoodUnit> addUnit(int foodId, String name, double grams) async {
    final id = await _db
        .into(_db.foodUnits)
        .insert(
          FoodUnitsCompanion.insert(foodId: foodId, name: name, grams: grams),
        );
    return (_db.select(
      _db.foodUnits,
    )..where((u) => u.id.equals(id))).getSingle();
  }

  Future<Food?> byId(int id) =>
      (_db.select(_db.foods)..where((f) => f.id.equals(id))).getSingleOrNull();

  /// „1 Riegel (40 g)“ → „Riegel“; ohne brauchbaren Text → „Portion“.
  static String _servingName(String? label) {
    final cleaned = label
        ?.replaceAll(RegExp(r'\(.*?\)'), '')
        .replaceFirst(RegExp(r'^\s*1\s+'), '')
        .trim();
    if (cleaned == null ||
        cleaned.isEmpty ||
        RegExp(r'^[\d.,\s]*(g|ml)?$').hasMatch(cleaned)) {
      return 'Portion';
    }
    return cleaned.length > 40 ? cleaned.substring(0, 40) : cleaned;
  }
}
