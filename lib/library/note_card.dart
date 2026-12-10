import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_parser.dart';

class NoteCard extends StatelessWidget {
  const NoteCard(this.note, {super.key});

  final NoteSummary note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final dark = theme.brightness == Brightness.dark;
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: dark ? SdColors.deep.withValues(alpha: .35) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: dark ? Colors.white12 : const Color(0xFFE3E9EF)),
      ),
      child: InkWell(
        onTap: () => context.push('/note/${note.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                note.title.isEmpty ? l.untitled : note.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
              ),
              if (note.excerpt.isNotEmpty && note.excerpt != note.title) ...[
                const SizedBox(height: 4),
                Text(note.excerpt, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final v in note.verses.take(3))
                    _Tag(formatVerseRef(v, lang), const Color(0xFFFFE6DE), const Color(0xFF9A3A1F)),
                  for (final t in note.themeNames) _Tag(t, const Color(0xFFE3F4EA), const Color(0xFF24553A)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (note.bookmarked) Icon(LucideIcons.bookmark, size: 14, color: theme.colorScheme.primary),
                  Text(
                    MaterialLocalizations.of(context).formatMediumDate(note.updatedAt),
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.bg, this.fg);
  final String text;
  final Color bg, fg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
    ),
  );
}
