import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tracking_app/shared/format.dart';

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  test('Anzeige mit Tausenderpunkt und Komma', () {
    expect(formatWhole(2600), '2.600');
    expect(formatDecimal(12.5), '12,5');
  });

  test('Eingabefelder ohne Tausenderpunkt, damit das Zurücklesen stimmt', () {
    for (final value in [2600.0, 1200.0, 12.5, 0.5, 100.0]) {
      expect(parseDecimal(formatInput(value)), value);
    }
    expect(formatInput(2600), '2600');
    expect(formatInput(12.5), '12,5');
  });

  test('parseDecimal versteht Komma und Punkt', () {
    expect(parseDecimal('12,5'), 12.5);
    expect(parseDecimal(' 12.5 '), 12.5);
    expect(parseDecimal(''), isNull);
    expect(parseDecimal('abc'), isNull);
  });
}
