import 'package:drift/drift.dart';

import '../../features/goals/domain/goal_type.dart';
import '../local_day.dart';

/// Woher ein Lebensmittel stammt.
enum FoodSource { openFoodFacts, builtin, custom }

/// Speichert [LocalDay] als Text `YYYY-MM-DD`. Lesbar und richtig sortierbar.
/// Als [JsonTypeConverter] auch im Backup (JSON) im selben Format.
class LocalDayConverter extends TypeConverter<LocalDay, String>
    with JsonTypeConverter<LocalDay, String> {
  const LocalDayConverter();

  @override
  LocalDay fromSql(String fromDb) => LocalDay.parse(fromDb);

  @override
  String toSql(LocalDay value) => value.toString();
}

/// Ein Lebensmittel mit Nährwerten pro 100 g (bzw. 100 ml).
/// Open-Food-Facts-Produkte werden hier zwischengespeichert, damit Suche
/// und Eintragen auch offline funktionieren.
class Foods extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get brand => text().nullable()();
  TextColumn get barcode => text().nullable().unique()();
  TextColumn get source => textEnum<FoodSource>()();
  BoolColumn get isLiquid => boolean().withDefault(const Constant(false))();
  RealColumn get kcalPer100 => real()();
  RealColumn get proteinPer100 => real()();
  RealColumn get carbsPer100 => real()();
  RealColumn get fatPer100 => real()();

  // Für schnelles Tracken: zuletzt benutzte Menge und Einheit vorausfüllen,
  // häufig benutzte Lebensmittel oben anzeigen.
  IntColumn get lastUnitId => integer().nullable()();
  RealColumn get lastUnitCount => real().nullable()();
  RealColumn get lastGrams => real().nullable()();
  DateTimeColumn get lastUsedAt => dateTime().nullable()();
  IntColumn get useCount => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Eine Portionseinheit für ein Lebensmittel, z. B. „Ei“ = 50 g.
/// Intern wird alles in Gramm gerechnet, die Einheit ist nur ein Faktor.
class FoodUnits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get foodId =>
      integer().references(Foods, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  RealColumn get grams => real()();
}

/// Eine eigene Mahlzeit als Vorlage, z. B. „Overnight Oats“.
class Meals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Ein Lebensmittel in einer eigenen Mahlzeit, z. B. „2 × Ei (100 g)“.
class MealItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mealId =>
      integer().references(Meals, #id, onDelete: KeyAction.cascade)();
  IntColumn get foodId =>
      integer().references(Foods, #id, onDelete: KeyAction.cascade)();
  RealColumn get grams => real()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  // Seit Schemaversion 2: Menge als Portion („2 × Ei“). Ohne Einheit gilt
  // [grams] in g bzw. ml. Wird die Einheit gelöscht, bleibt die Menge in g.
  IntColumn get unitId => integer().nullable().references(
    FoodUnits,
    #id,
    onDelete: KeyAction.setNull,
  )();
  RealColumn get unitCount => real().nullable()();
}

/// Ein Eintrag im Tagebuch.
///
/// Name und Nährwerte werden beim Eintragen kopiert. Ändert man später ein
/// Lebensmittel, bleiben vergangene Tage unverändert. Ohne [foodId] ist es
/// ein Schnelleintrag (nur kcal/Makros).
@TableIndex(name: 'diary_entries_day', columns: {#day})
class DiaryEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get day => text().map(const LocalDayConverter())();

  /// Abschnitt im Tag: 0 = Mahlzeit 1, 1 = Mahlzeit 2, …
  IntColumn get slot => integer()();

  IntColumn get foodId => integer().nullable().references(
    Foods,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get name => text()();
  RealColumn get grams => real().nullable()();
  TextColumn get unitName => text().nullable()();
  RealColumn get unitCount => real().nullable()();

  RealColumn get kcal => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Höchstens ein Gewicht pro Tag; ein neuer Wert überschreibt den alten.
class WeightEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get day => text().map(const LocalDayConverter()).unique()();
  RealColumn get weightKg => real()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Die Ziele des Nutzers (genau eine Zeile). Nur Kalorien sind Pflicht,
/// fehlende Makros berechnet der MacroCalculator.
class Goals extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get goalType => textEnum<GoalType>()();
  RealColumn get kcalTarget => real()();
  RealColumn get proteinTarget => real().nullable()();
  RealColumn get carbsTarget => real().nullable()();
  RealColumn get fatTarget => real().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// App-Einstellungen (genau eine Zeile).
class AppSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  /// Uhrzeit (0–23), ab der ein neuer Tag beginnt. Standard: Mitternacht.
  IntColumn get dayStartHour => integer().withDefault(const Constant(0))();

  /// Wie viele Mahlzeit-Abschnitte ein Tag standardmäßig hat.
  IntColumn get defaultMealSlots => integer().withDefault(const Constant(3))();

  BoolColumn get streakEnabled => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}
