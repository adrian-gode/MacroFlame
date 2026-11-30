import 'package:material_ui/material_ui.dart';

import 'core/router.dart';

class TrackingApp extends StatelessWidget {
  const TrackingApp({super.key});

  static const _seedColor = Colors.teal;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TrackingApp',
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seedColor),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
      ),
      locale: const Locale('de'),
      supportedLocales: const [Locale('de')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
