import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Datei-Zugriff fürs Backup: teilen und auswählen. Als Schnittstelle, damit
/// Tests ohne Teilen-Dialog und Dateiauswahl auskommen.
abstract interface class BackupFiles {
  /// Speichert [content] als Datei und öffnet den Teilen-Dialog (Drive,
  /// Mail, Dateien …).
  Future<void> share(String fileName, String content);

  /// Lässt den Nutzer eine Datei wählen; `null` bei Abbruch.
  Future<String?> pick();
}

class PlatformBackupFiles implements BackupFiles {
  const PlatformBackupFiles();

  @override
  Future<void> share(String fileName, String content) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(content);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'TrackingApp Backup',
      ),
    );
  }

  @override
  Future<String?> pick() async {
    // Kein Dateityp-Filter: Android erkennt .json je nach Speicherort
    // unterschiedlich, die Prüfung übernimmt der BackupService.
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return null;
    return files.single.xFile.readAsString();
  }
}
