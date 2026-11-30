import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/core/database/app_database.dart';

/// Diese Tests öffnen dieselbe Datenbankdatei mehrmals, wie bei mehreren
/// App-Starts. Mit einer In-Memory-Datenbank fiel der Fehler nicht auf.
void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('tracking_app_test');
    file = File('${dir.path}/app.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<List<AppSetting>> openAndReadSettings() async {
    final db = AppDatabase(NativeDatabase(file));
    final settings = await db.select(db.appSettings).get();
    await db.close();
    return settings;
  }

  test('mehrere Starts legen keine weiteren Einstellungszeilen an', () async {
    for (var i = 0; i < 3; i++) {
      final settings = await openAndReadSettings();
      expect(settings, hasLength(1), reason: 'Start ${i + 1}');
      expect(settings.single.id, 1);
    }
  });

  test(
    'doppelte Einstellungszeilen aus alten Versionen werden entfernt',
    () async {
      // Zustand wie auf dem Testhandy: mehrere Zeilen mit Standardwerten.
      final db = AppDatabase(NativeDatabase(file));
      await db.select(db.appSettings).get();
      for (var i = 0; i < 4; i++) {
        await db.customStatement('INSERT INTO app_settings DEFAULT VALUES');
      }
      expect(await db.select(db.appSettings).get(), hasLength(5));
      await db.close();

      final settings = await openAndReadSettings();
      expect(settings, hasLength(1));
      expect(settings.single.streakEnabled, isTrue);
    },
  );
}
