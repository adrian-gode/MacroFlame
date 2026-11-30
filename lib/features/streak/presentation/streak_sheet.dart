import 'package:material_ui/material_ui.dart';

import '../domain/streak_calculator.dart';
import 'streak_badge.dart';

/// Details zur Streak: aktuelle und längste Serie, alle Stufen.
Future<void> showStreakSheet(BuildContext context, StreakInfo streak) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _StreakSheet(streak: streak),
  );
}

String _days(int n) => n == 1 ? '1 Tag' : '$n Tage';

/// Platzhalter für noch nicht erreichte Stufen.
class _MysteryTier extends StatelessWidget {
  const _MysteryTier();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Text(
            '?',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('???', style: theme.textTheme.labelSmall),
      ],
    );
  }
}

class _StreakSheet extends StatelessWidget {
  const _StreakSheet({required this.streak});

  final StreakInfo streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final style = streakTierStyles[streak.tier];
    // Kommende Stufen bleiben eine Überraschung: Gezeigt werden nur schon
    // erreichte Stufen (auch aus früheren Serien) und ein „?“ für den Rest.
    final unlocked = streakTierThresholds
        .where((t) => streak.longest >= t)
        .length;
    final moreToCome = unlocked < streakTierThresholds.length;

    // Scrollbar, damit alles auch auf kleinen Bildschirmen erreichbar ist.
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StreakIcon(tier: streak.tier, size: 72),
              const SizedBox(height: 12),
              Text(
                '${_days(streak.current)} in Folge',
                style: theme.textTheme.headlineSmall,
              ),
              if (streak.tier > 0) Text('Stufe: ${style.name}', style: muted),
              const SizedBox(height: 4),
              Text('Längste Serie: ${_days(streak.longest)}', style: muted),
              if (!streak.trackedToday && streak.current > 0) ...[
                const SizedBox(height: 4),
                Text('Heute ist noch nichts eingetragen.', style: muted),
              ],
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  for (var i = 1; i <= unlocked; i++)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StreakIcon(tier: i, size: 40, dimmed: streak.tier < i),
                        const SizedBox(height: 4),
                        Text(
                          streakTierStyles[i].name,
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  if (moreToCome) const _MysteryTier(),
                ],
              ),
              if (moreToCome) ...[
                const SizedBox(height: 12),
                Text(
                  unlocked == 0
                      ? 'Bleib dran, das Symbol verändert sich mit der Zeit.'
                      : 'Es gibt noch weitere Stufen zu entdecken.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Ein Tag zählt, sobald du mindestens einen Eintrag hast. '
                'Ein ganzer Tag ohne Eintrag beendet die Serie.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
