import 'package:material_ui/material_ui.dart';

import '../domain/streak_calculator.dart';

/// Aussehen einer Streak-Stufe. Index = [StreakInfo.tier].
class StreakTierStyle {
  const StreakTierStyle({
    required this.name,
    required this.icon,
    required this.colors,
  });

  final String name;
  final IconData icon;

  /// Verlauf des Hintergrunds; leer = kein Hintergrund.
  final List<Color> colors;
}

const streakTierStyles = <StreakTierStyle>[
  StreakTierStyle(
    name: 'Start',
    icon: Icons.local_fire_department_outlined,
    colors: [],
  ),
  StreakTierStyle(
    name: 'Funke',
    icon: Icons.local_fire_department,
    colors: [Color(0xFFFFE0B2), Color(0xFFFFB74D)],
  ),
  StreakTierStyle(
    name: 'Flamme',
    icon: Icons.local_fire_department,
    colors: [Color(0xFFFFB74D), Color(0xFFFB8C00)],
  ),
  StreakTierStyle(
    name: 'Feuer',
    icon: Icons.local_fire_department,
    colors: [Color(0xFFFF8A65), Color(0xFFE64A19)],
  ),
  StreakTierStyle(
    name: 'Lodern',
    icon: Icons.local_fire_department,
    colors: [Color(0xFFEF5350), Color(0xFFB71C1C)],
  ),
  StreakTierStyle(
    name: 'Inferno',
    icon: Icons.whatshot,
    colors: [Color(0xFFBA68C8), Color(0xFF6A1B9A)],
  ),
  StreakTierStyle(
    name: 'Legende',
    icon: Icons.whatshot,
    colors: [Color(0xFFFFE082), Color(0xFFFF8F00)],
  ),
];

/// Rundes Flammen-Symbol, das mit jeder Stufe kräftiger wird.
class StreakIcon extends StatelessWidget {
  const StreakIcon({
    super.key,
    required this.tier,
    this.size = 32,
    this.dimmed = false,
  });

  final int tier;
  final double size;

  /// Blass darstellen, z. B. wenn heute noch nichts eingetragen ist oder
  /// die Stufe noch nicht erreicht wurde.
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final style = streakTierStyles[tier.clamp(0, streakTierStyles.length - 1)];
    final hasBackground = style.colors.isNotEmpty;
    final icon = Icon(
      style.icon,
      size: size * 0.62,
      color: hasBackground
          ? Colors.white
          : Theme.of(context).colorScheme.onSurfaceVariant,
    );

    return Opacity(
      opacity: dimmed ? 0.4 : 1,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: hasBackground
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: style.colors,
                )
              : null,
          border: hasBackground
              ? null
              : Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          // Ab „Lodern“ leuchtet das Symbol leicht.
          boxShadow: tier >= 4 && !dimmed
              ? [
                  BoxShadow(
                    color: style.colors.last.withValues(alpha: 0.5),
                    blurRadius: size * 0.3,
                  ),
                ]
              : null,
        ),
        child: icon,
      ),
    );
  }
}

/// Kompakte Anzeige für die App-Leiste: Symbol und Anzahl Tage.
class StreakBadge extends StatelessWidget {
  const StreakBadge({super.key, required this.streak, required this.onTap});

  final StreakInfo streak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message:
          'Streak: ${streak.current == 1 ? '1 Tag' : '${streak.current} Tage'}',
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StreakIcon(
                tier: streak.tier,
                size: 28,
                // Serie läuft, aber heute fehlt noch ein Eintrag.
                dimmed: !streak.trackedToday && streak.current > 0,
              ),
              const SizedBox(width: 4),
              Text(
                '${streak.current}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
