import 'package:material_ui/material_ui.dart';

import '../../shared/placeholder_body.dart';

class WeightPage extends StatelessWidget {
  const WeightPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gewicht')),
      body: const PlaceholderBody(
        icon: Icons.show_chart,
        text: 'Hier kommen Gewichtseinträge und der Verlauf mit Trendlinie.',
      ),
    );
  }
}
