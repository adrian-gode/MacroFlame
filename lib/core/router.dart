import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/diary/diary_page.dart';
import '../features/meals/meals_page.dart';
import '../features/profile/profile_page.dart';
import '../features/weight/weight_page.dart';

/// Die Hauptbereiche der App, je ein Tab in der unteren Leiste.
///
/// Eine Funktion statt eines globalen Objekts: Jede App-Instanz bekommt
/// ihre eigene Navigation. Sonst merkt sich der Router den zuletzt offenen
/// Tab über Tests hinweg.
GoRouter createAppRouter() => GoRouter(
  initialLocation: '/diary',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/diary', builder: (_, _) => const DiaryPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/weight', builder: (_, _) => const WeightPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/meals', builder: (_, _) => const MealsPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
          ],
        ),
      ],
    ),
  ],
);

class _AppShell extends StatelessWidget {
  const _AppShell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        // Erneutes Tippen auf den aktiven Tab springt zu dessen Startseite.
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book),
            label: 'Tagebuch',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_weight_outlined),
            selectedIcon: Icon(Icons.monitor_weight),
            label: 'Gewicht',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu),
            label: 'Mahlzeiten',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
