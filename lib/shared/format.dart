import 'package:intl/intl.dart';

final _whole = NumberFormat('#,##0', 'de');
final _oneDecimal = NumberFormat('#,##0.#', 'de');

/// 1234.4 → „1.234“
String formatWhole(num value) => _whole.format(value.round());

/// 12.5 → „12,5“, 12.0 → „12“
String formatDecimal(num value) => _oneDecimal.format(value);

/// Liest Zahlen mit Komma oder Punkt („12,5“ und „12.5“).
double? parseDecimal(String input) {
  final cleaned = input.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}
