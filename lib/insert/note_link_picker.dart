import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_parser.dart' show normalizeForMatch;

/// Picks another note (not [excludeId], not in the trash) by title.
Future<NoteSummary?> pickNoteToLink(BuildContext context, WidgetRef ref, String excludeId) async {
  final all = await ref.read(noteRepositoryProvider).watchNotes(const NoteFilter()).first;
  if (!context.mounted) return null;
  final notes = all.where((n) => n.id != excludeId).toList();
  return showDialog<NoteSummary>(
    context: context,
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      var query = '';
      return StatefulBuilder(
        builder: (ctx, setState) {
          final q = normalizeForMatch(query.trim());
          final shown = [
            for (final n in notes)
              if (q.isEmpty || normalizeForMatch(n.title).contains(q)) n,
          ];
          return AlertDialog(
            title: Text(l.insertLink),
            content: SizedBox(
              width: 400,
              height: 360,
              child: Column(
                children: [
                  TextField(
                    key: const Key('linkSearch'),
                    autofocus: true,
                    decoration: InputDecoration(prefixIcon: const Icon(LucideIcons.search), hintText: l.searchHint),
                    onChanged: (v) => setState(() => query = v),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final n in shown)
                          ListTile(
                            key: Key('linkTarget-${n.id}'),
                            leading: const Icon(LucideIcons.fileText),
                            title: Text(n.title.isEmpty ? l.untitled : n.title),
                            onTap: () => Navigator.pop(ctx, n),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel))],
          );
        },
      );
    },
  );
}
