import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app.dart';
import 'package:tracking_app/core/database/app_database.dart';
import 'package:tracking_app/core/local_day.dart';
import 'package:tracking_app/core/providers.dart';
import 'package:tracking_app/features/backup/data/backup_files.dart';
import 'package:tracking_app/features/diary/data/diary_repository.dart';
import 'package:tracking_app/features/foods/domain/nutrition.dart';
import 'package:tracking_app/features/profile/profile_page.dart';

import '../app_test.dart' show settle;
import 'food_and_diary_repository_test.dart' show FakeRemote;

/// Merkt sich die „geteilte“ Datei und liefert beim Auswählen [toPick].
class FakeBackupFiles implements BackupFiles {
  String? sharedName;
  String? sharedContent;
  String? toPick;

  @override
  Future<void> share(String fileName, String content) async {
    sharedName = fileName;
    sharedContent = content;
  }

  @override
  Future<String?> pick() async => toPick;
}

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  testWidgets('Backup erstellen und wiederherstellen über das Profil', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final files = FakeBackupFiles();
    await tester.runAsync(
      () => DiaryRepository(db).addQuick(
        day: LocalDay.today(),
        slot: 0,
        name: 'Döner',
        nutrition: const Nutrition(kcal: 850, protein: 40, carbs: 80, fat: 38),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          foodRemoteSourceProvider.overrideWithValue(FakeRemote()),
          backupFilesProvider.overrideWithValue(files),
        ],
        child: const TrackingApp(),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Profil'));
    await settle(tester);

    Future<void> tapButton(String label) async {
      final button = find.text(label);
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find
            .descendant(
              of: find.byType(ProfilePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(button);
      // Datenbankarbeit braucht echte Zeit.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await settle(tester);
    }

    // Erstellen: Datei mit Datum im Namen und dem Eintrag als Inhalt.
    await tapButton('Backup erstellen');
    expect(
      files.sharedName,
      matches(r'^tracking_app_backup_\d{4}-\d\d-\d\d\.json$'),
    );
    expect(files.sharedContent, contains('Döner'));

    // Eintrag löschen, dann Backup wiederherstellen.
    await tester.runAsync(() => db.delete(db.diaryEntries).go());
    files.toPick = files.sharedContent;
    await tapButton('Backup wiederherstellen');
    expect(find.text('Backup wiederherstellen?'), findsOneWidget);
    expect(find.textContaining('1 Tagebucheinträgen'), findsOneWidget);
    await tester.tap(find.text('Ersetzen'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await settle(tester);
    expect(find.text('Backup wiederhergestellt.'), findsOneWidget);

    final entries = await tester.runAsync(
      () => db.select(db.diaryEntries).get(),
    );
    expect(entries!.single.name, 'Döner');

    // Falsche Datei: verständliche Meldung, keine Rückfrage.
    files.toPick = '{"irgendwas": true}';
    await tapButton('Backup wiederherstellen');
    expect(find.text('Die Datei ist kein Backup dieser App.'), findsOneWidget);
    expect(find.text('Backup wiederherstellen?'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closing;
  });
}
