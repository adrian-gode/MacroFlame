/// Ein Kalendertag ohne Uhrzeit und ohne Zeitzone, z. B. 2026-11-30.
///
/// Jeder Tagebuch- und Gewichtseintrag bekommt beim Anlegen einen festen
/// [LocalDay]. So verschieben sich alte Einträge nicht, wenn der Nutzer später
/// die Uhrzeit für den Tageswechsel ändert.
class LocalDay implements Comparable<LocalDay> {
  const LocalDay(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  /// Ordnet einen Zeitpunkt einem Tag zu. Liegt [dateTime] vor
  /// [dayStartHour] Uhr, zählt er noch zum Vortag (für Nachteulen).
  factory LocalDay.fromDateTime(DateTime dateTime, {int dayStartHour = 0}) {
    assert(dayStartHour >= 0 && dayStartHour < 24);
    final shifted = dateTime.subtract(Duration(hours: dayStartHour));
    return LocalDay(shifted.year, shifted.month, shifted.day);
  }

  factory LocalDay.today({int dayStartHour = 0}) =>
      LocalDay.fromDateTime(DateTime.now(), dayStartHour: dayStartHour);

  /// Liest das Format `YYYY-MM-DD`, wie es in der Datenbank steht.
  factory LocalDay.parse(String value) {
    final parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('Ungültiger Tag: $value');
    }
    return LocalDay(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  // Rechnen über UTC, damit Sommer-/Winterzeit keine Tage verschluckt.
  DateTime get _utc => DateTime.utc(year, month, day);

  LocalDay addDays(int days) {
    final d = _utc.add(Duration(days: days));
    return LocalDay(d.year, d.month, d.day);
  }

  LocalDay get previous => addDays(-1);
  LocalDay get next => addDays(1);

  /// Anzahl Tage von [other] bis zu diesem Tag (positiv, wenn dieser später ist).
  int differenceInDays(LocalDay other) => _utc.difference(other._utc).inDays;

  /// Lokaler Mitternachtszeitpunkt, z. B. für Datumsformatierung.
  DateTime toDateTime() => DateTime(year, month, day);

  @override
  int compareTo(LocalDay other) => toString().compareTo(other.toString());

  bool isBefore(LocalDay other) => compareTo(other) < 0;
  bool isAfter(LocalDay other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is LocalDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
