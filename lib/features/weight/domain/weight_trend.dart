import '../../../core/local_day.dart';

/// Ein Gewichtswert an einem Tag (gemessen oder als Trend berechnet).
class WeightPoint {
  const WeightPoint(this.day, this.weightKg);

  final LocalDay day;
  final double weightKg;

  @override
  String toString() => 'WeightPoint($day, $weightKg)';
}

/// Gleitender Durchschnitt: Für jeden Messtag der Mittelwert aller Messungen
/// der letzten [windowDays] Tage (inklusive des Tages selbst).
///
/// Das Tagesgewicht schwankt durch Wasser und Essen leicht um 1–2 kg. Der
/// Trend glättet das und zeigt, wohin es wirklich geht. Gerechnet wird nach
/// Kalendertagen, nicht nach Anzahl Einträgen: Lücken (z. B. Urlaub) ziehen
/// so keine alten Werte in den Trend.
List<WeightPoint> movingAverage(
  List<WeightPoint> entries, {
  int windowDays = 7,
}) {
  final sorted = [...entries]..sort((a, b) => a.day.compareTo(b.day));
  return [
    for (final point in sorted)
      WeightPoint(
        point.day,
        _average(
          sorted.where(
            (p) =>
                !p.day.isAfter(point.day) &&
                point.day.differenceInDays(p.day) < windowDays,
          ),
        ),
      ),
  ];
}

double _average(Iterable<WeightPoint> points) =>
    points.fold(0.0, (sum, p) => sum + p.weightKg) / points.length;

/// Veränderung des Trends in den letzten [days] Tagen: letzter Trendwert
/// minus Trendwert von vor [days] Tagen (oder dem letzten Wert davor).
/// `null`, wenn es dafür noch nicht genug Daten gibt.
double? trendChange(List<WeightPoint> trend, {int days = 7}) {
  if (trend.length < 2) return null;
  final latest = trend.last;
  final cutoff = latest.day.addDays(-days);
  final before = trend.lastWhere(
    (p) => !p.day.isAfter(cutoff),
    orElse: () => trend.first,
  );
  if (before.day == latest.day) return null;
  return latest.weightKg - before.weightKg;
}
