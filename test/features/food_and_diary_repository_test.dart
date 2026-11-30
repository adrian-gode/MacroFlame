import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/features/diary/data/diary_repository.dart';
import 'package:tracking_app/features/foods/data/food_remote_source.dart';
import 'package:tracking_app/features/foods/data/food_repository.dart';
import 'package:tracking_app/features/foods/domain/nutrition.dart';

class FakeRemote implements FoodRemoteSource {
  FakeRemote({this.products = const {}});

  /// Produkte, die per Barcode „online“ gefunden werden.
  final Map<String, RemoteFood> products;
  final lookups = <String>[];

  @override
  Future<List<RemoteSearchHit>> search(String query) async => [];

  @override
  Future<RemoteFood?> findByBarcode(String barcode) async {
    lookups.add(barcode);
    return products[barcode];
  }
}

const skyr = RemoteFood(
  barcode: '4000000000001',
  name: 'Skyr Natur',
  brand: 'Testmarke',
  kcalPer100: 63,
  proteinPer100: 11,
  carbsPer100: 4,
  fatPer100: 0.2,
  servingGrams: 150,
  servingLabel: '1 Becher (150 g)',
);

void main() {
  late AppDatabase db;
  late FoodRepository foods;
  late DiaryRepository diary;
  const day = LocalDay(2026, 11, 30);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    foods = FoodRepository(db, FakeRemote());
    diary = DiaryRepository(db);
  });
  tearDown(() => db.close());

  test('Nutrition rechnet von 100 g auf die Menge um', () {
    const per100 = Nutrition(kcal: 143, protein: 12.6, carbs: 0.7, fat: 9.9);
    final n = per100.forGrams(150);
    expect(n.kcal, closeTo(214.5, 0.001));
    expect(n.protein, closeTo(18.9, 0.001));
  });

  test('Online-Produkt wird mit Herstellerportion gespeichert', () async {
    final food = await foods.saveRemote(skyr);
    expect(food.source, FoodSource.openFoodFacts);
    final units = await foods.unitsFor(food.id);
    expect(units.single.name, 'Becher');
    expect(units.single.grams, 150);
  });

  test('erneutes Speichern legt kein Duplikat an', () async {
    final first = await foods.saveRemote(skyr);
    final second = await foods.saveRemote(skyr);
    expect(second.id, first.id);
    expect(await db.select(db.foods).get(), hasLength(1));
    expect(await foods.unitsFor(first.id), hasLength(1));
  });

  test('lokale Suche findet über Name und Marke, mehrere Wörter', () async {
    await foods.saveRemote(skyr);
    expect(await foods.searchLocal('skyr'), hasLength(1));
    expect(await foods.searchLocal('testmarke natur'), hasLength(1));
    expect(await foods.searchLocal('skyr erdbeer'), isEmpty);
  });

  test(
    'lokale Suche ignoriert Groß-/Kleinschreibung auch bei Umlauten',
    () async {
      await foods.saveRemote(
        const RemoteFood(
          barcode: '4000000000002',
          name: 'Äpfel Elstar',
          kcalPer100: 52,
          proteinPer100: 0.3,
          carbsPer100: 11.4,
          fatPer100: 0.2,
        ),
      );
      expect(await foods.searchLocal('äpfel'), hasLength(1));
      expect(await foods.searchLocal('ÄPFEL elstar'), hasLength(1));
      expect(await foods.searchLocal('SKYR'), isEmpty);
    },
  );

  test(
    'Eintragen mit Einheit berechnet Nährwerte und merkt sich die Menge',
    () async {
      final food = await foods.saveRemote(skyr);
      final becher = (await foods.unitsFor(food.id)).single;

      await diary.addFood(
        day: day,
        slot: 1,
        food: food,
        grams: 300,
        unit: becher,
        unitCount: 2,
      );

      final entry = (await diary.watchDay(day).first).single;
      expect(entry.slot, 1);
      expect(entry.kcal, closeTo(189, 0.001));
      expect(entry.protein, closeTo(33, 0.001));
      expect(entry.unitName, 'Becher');
      expect(entry.unitCount, 2);

      final updated = (await foods.searchLocal('skyr')).single;
      expect(updated.lastUnitId, becher.id);
      expect(updated.lastUnitCount, 2);
      expect(updated.lastGrams, 300);
      expect(updated.useCount, 1);

      final recent = await foods.watchRecent().first;
      expect(recent.single.id, food.id);
    },
  );

  test(
    'Eintragen in Gramm setzt die zuletzt benutzte Einheit zurück',
    () async {
      final food = await foods.saveRemote(skyr);
      final becher = (await foods.unitsFor(food.id)).single;
      await diary.addFood(
        day: day,
        slot: 0,
        food: food,
        grams: 150,
        unit: becher,
        unitCount: 1,
      );
      await diary.addFood(day: day, slot: 0, food: food, grams: 200);

      final updated = (await foods.searchLocal('skyr')).single;
      expect(updated.lastUnitId, isNull);
      expect(updated.lastGrams, 200);
      expect(updated.useCount, 2);
    },
  );

  test('Menge ändern rechnet Nährwerte neu und wechselt die Einheit', () async {
    final food = await foods.saveRemote(skyr);
    final becher = (await foods.unitsFor(food.id)).single;
    await diary.addFood(day: day, slot: 0, food: food, grams: 100);
    final entry = (await diary.watchDay(day).first).single;

    await diary.updateFood(
      entry: entry,
      food: food,
      grams: 300,
      unit: becher,
      unitCount: 2,
    );

    final updated = (await diary.watchDay(day).first).single;
    expect(updated.id, entry.id);
    expect(updated.kcal, closeTo(189, 0.001));
    expect(updated.unitName, 'Becher');
    expect(updated.unitCount, 2);
    expect(updated.slot, 0);
    expect(updated.day, day);
  });

  test('Schnelleintrag bearbeiten', () async {
    await diary.addQuick(
      day: day,
      slot: 0,
      name: 'Pizza',
      nutrition: const Nutrition(kcal: 900, protein: 35, carbs: 100, fat: 38),
    );
    final entry = (await diary.watchDay(day).first).single;
    await diary.updateQuick(
      entry: entry,
      name: 'Halbe Pizza',
      nutrition: const Nutrition(kcal: 450, protein: 17, carbs: 50, fat: 19),
    );
    final updated = (await diary.watchDay(day).first).single;
    expect(updated.name, 'Halbe Pizza');
    expect(updated.kcal, 450);
  });

  test('Löschen und Rückgängig', () async {
    await diary.addQuick(
      day: day,
      slot: 0,
      name: 'Pizza',
      nutrition: const Nutrition(kcal: 900, protein: 35, carbs: 100, fat: 38),
    );
    final entry = (await diary.watchDay(day).first).single;

    await diary.delete(entry);
    expect(await diary.watchDay(day).first, isEmpty);

    await diary.restore(entry);
    final restored = (await diary.watchDay(day).first).single;
    expect(restored.id, entry.id);
    expect(restored.grams, isNull);
  });

  test('Einträge anderer Tage erscheinen nicht', () async {
    await diary.addQuick(
      day: day.previous,
      slot: 0,
      name: 'Gestern',
      nutrition: const Nutrition(kcal: 100, protein: 0, carbs: 0, fat: 0),
    );
    expect(await diary.watchDay(day).first, isEmpty);
  });
}
