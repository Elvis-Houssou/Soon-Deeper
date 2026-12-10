import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';

final trashProvider = StreamProvider<List<NoteSummary>>((ref) => ref.watch(noteRepositoryProvider).watchTrash());

/// Notes kept 30 days before permanent deletion.
const trashRetention = Duration(days: 30);

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(noteRepositoryProvider);
    final list = ref.watch(trashProvider).value ?? const [];

    Future<void> confirmDelete(NoteSummary n) async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(l.deleteForeverConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.delete),
            ),
          ],
        ),
      );
      if (ok == true) await repo.deleteTrashedNote(n.id);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.trash)),
      body: list.isEmpty
          ? Center(child: Text(l.trashEmpty))
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(l.trashInfo, style: Theme.of(context).textTheme.bodySmall),
                ),
                for (final n in list)
                  ListTile(
                    title: Text(n.title.isEmpty ? l.untitled : n.title),
                    subtitle: n.excerpt.isEmpty ? null : Text(n.excerpt, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l.restore,
                          icon: const Icon(LucideIcons.archiveRestore),
                          onPressed: () => repo.restoreNote(n.id),
                        ),
                        IconButton(
                          tooltip: l.deleteForever,
                          icon: const Icon(LucideIcons.trash),
                          onPressed: () => confirmDelete(n),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
