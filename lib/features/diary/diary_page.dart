import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/local_day.dart';

/// Das Tagebuch eines Tages: Tageswechsel oben, darunter die Mahlzeiten.
/// Noch ohne Daten, das Eintragen folgt im nächsten Schritt.
class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  // TODO: dayStartHour aus den Einstellungen lesen.
  LocalDay _day = LocalDay.today();
  final int _mealSlots = 3;

  String _dayLabel(LocalDay day) {
    final today = LocalDay.today();
    if (day == today) return 'Heute';
    if (day == today.previous) return 'Gestern';
    if (day == today.next) return 'Morgen';
    return DateFormat('EEE, d. MMM', 'de').format(day.toDateTime());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Vorheriger Tag',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _day = _day.previous),
            ),
            Text(_dayLabel(_day)),
            IconButton(
              tooltip: 'Nächster Tag',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() => _day = _day.next),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var slot = 0; slot < _mealSlots; slot++)
            Card(
              child: ListTile(
                title: Text('Mahlzeit ${slot + 1}'),
                subtitle: const Text('Noch keine Einträge'),
                trailing: const Icon(Icons.add),
              ),
            ),
        ],
      ),
    );
  }
}
