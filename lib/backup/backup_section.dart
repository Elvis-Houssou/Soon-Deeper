import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/app_localizations.dart';
import 'backup.dart';
import 'file_io.dart';

/// Settings tiles: create a backup file, restore one.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  bool _busy = false;

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() => _run(() async {
    final l = AppLocalizations.of(context);
    final bytes = await createBackup(ref.read(databaseProvider), ref.read(imageStoreProvider));
    if (!mounted) return;
    final name = 'soon-deeper-${l.backupFileStem}-${fileDate(DateTime.now())}.zip';
    if (await ref.read(saveBytesProvider)(context, bytes, name, 'zip') && mounted) _say(l.backupSaved);
  });

  Future<void> _restore() async {
    final l = AppLocalizations.of(context);
    final bytes = await ref.read(pickBytesProvider)(context, 'zip');
    if (bytes == null || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.backupRestore),
        content: Text(l.backupRestoreConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(
            key: const Key('backupRestoreOk'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.backupRestoreAction),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() async {
      try {
        final s = await restoreBackup(ref.read(databaseProvider), ref.read(imageStoreProvider), bytes);
        if (mounted) _say(l.backupRestored(s.added, s.updated));
      } on BackupException catch (e) {
        if (mounted) {
          _say(switch (e.error) {
            BackupError.notABackup => l.backupNotABackup,
            BackupError.newerVersion => l.backupNewer,
            BackupError.damaged => l.backupDamaged,
            BackupError.writeFailed => l.backupWriteFailed,
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(l.backupSection, style: Theme.of(context).textTheme.titleSmall),
        ),
        if (_busy) const LinearProgressIndicator(),
        ListTile(
          key: const Key('backupCreate'),
          leading: const Icon(LucideIcons.archive),
          title: Text(l.backupCreate),
          enabled: !_busy,
          onTap: _create,
        ),
        ListTile(
          key: const Key('backupRestore'),
          leading: const Icon(LucideIcons.archiveRestore),
          title: Text(l.backupRestore),
          enabled: !_busy,
          onTap: _restore,
        ),
      ],
    );
  }
}
