import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_body.dart';

class MealsPage extends StatelessWidget {
  const MealsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mahlzeiten')),
      body: const PlaceholderBody(
        icon: Icons.restaurant_menu,
        text: 'Hier kommen deine eigenen Mahlzeiten und Lebensmittel.',
      ),
    );
  }
}
