import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../data/backup_service.dart';

/// Backup erstellen und wiederherstellen (im Profil).
class BackupCard extends ConsumerStatefulWidget {
  const BackupCard({super.key});

  @override
  ConsumerState<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends ConsumerState<BackupCard> {
  bool _busy = false;

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() => _run(() async {
    final json = await ref.read(backupServiceProvider).exportJson();
    final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await ref
        .read(backupFilesProvider)
        .share('tracking_app_backup_$date.json', json);
  });

  Future<void> _import() => _run(() async {
    final json = await ref.read(backupFilesProvider).pick();
    if (json == null || !mounted) return;

    final service = ref.read(backupServiceProvider);
    final BackupSummary summary;
    try {
      summary = service.inspect(json);
    } on BackupException catch (e) {
      _message(e.message);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmRestoreDialog(summary: summary),
    );
    if (confirmed != true || !mounted) return;

    try {
      await service.restore(json);
      if (mounted) _message('Backup wiederhergestellt.');
    } on BackupException catch (e) {
      if (mounted) _message(e.message);
    }
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Daten sichern', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Deine Daten liegen nur auf diesem Handy. Erstelle ab und zu '
              'ein Backup und speichere es z. B. in Google Drive oder schick '
              'es dir per Mail, damit du sie auf einem neuen Handy '
              'wiederherstellen kannst.',
            ),
            const SizedBox(height: 12),
            if (_busy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.upload_file),
              label: const Text('Backup erstellen'),
              onPressed: _busy ? null : _export,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.restore),
              label: const Text('Backup wiederherstellen'),
              onPressed: _busy ? null : _import,
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmRestoreDialog extends StatelessWidget {
  const _ConfirmRestoreDialog({required this.summary});

  final BackupSummary summary;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat(
      "d. MMMM yyyy 'um' HH:mm",
      'de',
    ).format(summary.exportedAt);
    return AlertDialog(
      title: const Text('Backup wiederherstellen?'),
      content: Text(
        'Backup vom $date mit ${summary.diaryEntries} Tagebucheinträgen, '
        '${summary.foods} Lebensmitteln und ${summary.weightEntries} '
        'Gewichtswerten.\n\n'
        'Alle aktuellen Daten auf diesem Handy werden dabei ersetzt. '
        'Das lässt sich nicht rückgängig machen.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Ersetzen'),
        ),
      ],
    );
  }
}
