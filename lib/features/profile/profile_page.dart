import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_body.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: const PlaceholderBody(
        icon: Icons.tune,
        text: 'Hier kommen Ziele, Streak und Einstellungen.',
      ),
    );
  }
}
