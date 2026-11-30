import '../../../core/local_day.dart';

/// Ab wie vielen Tagen in Folge das Streak-Icon die nächste Stufe erreicht.
const List<int> streakTierThresholds = [3, 7, 14, 30, 100, 365];

class StreakInfo {
  const StreakInfo({required this.current, required this.longest});

  /// Aktuelle Serie. Hat der Nutzer heute noch nichts eingetragen, zählt die
  /// Serie bis gestern weiter, sie reißt erst, wenn ein ganzer Tag fehlt.
  final int current;
  final int longest;

  /// 0 = noch keine Stufe, 1 = ab 3 Tagen, … 6 = ab 365 Tagen.
  int get tier => streakTierThresholds.where((t) => current >= t).length;
}

/// Ein Tag zählt als getrackt, sobald er mindestens einen Eintrag hat.
/// Die Ziele müssen dafür nicht erreicht sein.
StreakInfo calculateStreak(Iterable<LocalDay> trackedDays, LocalDay today) {
  final days = trackedDays.where((d) => !d.isAfter(today)).toSet();
  if (days.isEmpty) return const StreakInfo(current: 0, longest: 0);

  var current = 0;
  var cursor = days.contains(today) ? today : today.previous;
  while (days.contains(cursor)) {
    current++;
    cursor = cursor.previous;
  }

  final sorted = days.toList()..sort();
  var longest = 1;
  var run = 1;
  for (var i = 1; i < sorted.length; i++) {
    run = sorted[i].differenceInDays(sorted[i - 1]) == 1 ? run + 1 : 1;
    if (run > longest) longest = run;
  }

  return StreakInfo(current: current, longest: longest);
}
