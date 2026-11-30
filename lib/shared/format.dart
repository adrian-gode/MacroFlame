import 'package:intl/intl.dart';

final _whole = NumberFormat('#,##0', 'de');
final _oneDecimal = NumberFormat('#,##0.#', 'de');

/// 1234.4 → „1.234“
String formatWhole(num value) => _whole.format(value.round());

/// 12.5 → „12,5“, 12.0 → „12“
String formatDecimal(num value) => _oneDecimal.format(value);

final _input = NumberFormat('0.#', 'de');

/// Für vorausgefüllte Eingabefelder: ohne Tausenderpunkt (2600 → „2600“,
/// 12.5 → „12,5“). Mit Tausenderpunkt würde [parseDecimal] „2.600“ als 2,6
/// lesen.
String formatInput(num value) => _input.format(value);

/// Liest Zahlen mit Komma oder Punkt („12,5“ und „12.5“).
double? parseDecimal(String input) {
  final cleaned = input.trim().replaceAll(',', '.');
  if (cleaned.isEmpty) return null;
  return double.tryParse(cleaned);
}
