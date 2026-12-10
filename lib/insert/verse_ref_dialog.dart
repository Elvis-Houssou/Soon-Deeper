import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../l10n/app_localizations.dart';
import '../verses/book_names_en.dart';
import '../verses/book_names_fr.dart';
import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';

/// The whole of [text] as one reference, or null.
VerseMatch? wholeVerseRef(String text) {
  final t = text.trim();
  return findVerseRefs(t).where((m) => m.start == 0 && m.end == t.length).firstOrNull;
}

/// Asks for any reference: book-name completion, live check, and the references used most recently.
/// Returns the reference text, or null.
Future<String?> showVerseRefDialog(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _VerseRefDialog());

class _VerseRefDialog extends ConsumerStatefulWidget {
  const _VerseRefDialog();

  @override
  ConsumerState<_VerseRefDialog> createState() => _VerseRefDialogState();
}

class _VerseRefDialogState extends ConsumerState<_VerseRefDialog> {
  final _c = TextEditingController();
  late final Future<List<VerseRef>> _recent = ref.read(verseIndexRepositoryProvider).recentRefs();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Book names starting with what is typed, while no chapter is typed yet.
  List<(String, String)> _books(String lang) {
    final typed = normalizeForMatch(_c.text.trim());
    if (typed.isEmpty || RegExp(r'[a-z].*\d').hasMatch(typed)) return const [];
    final names = lang == 'fr' ? bookNamesFr : bookNamesEn;
    return [
      for (final e in names.entries)
        if (normalizeForMatch(e.value.first).startsWith(typed) && normalizeForMatch(e.value.first) != typed)
          (e.key, e.value.first),
    ].take(6).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final match = wholeVerseRef(_c.text);
    final books = _books(lang);
    return AlertDialog(
      title: Text(l.insertVerse),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('verseRefField'),
              controller: _c,
              autofocus: true,
              decoration: InputDecoration(labelText: l.verseReference, hintText: 'Jean 3:16, Ps 23, 1 Co 13:4-7'),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => match == null ? null : Navigator.pop(context, _c.text.trim()),
            ),
            const SizedBox(height: 6),
            // No verdict while only a book name is being typed.
            if (match != null || RegExp(r'\d').hasMatch(_c.text))
              Text(
                match != null ? formatVerseRef(match.ref, lang) : l.verseRefUnknown,
                key: const Key('verseRefPreview'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: match != null ? theme.colorScheme.primary : theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (books.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (osis, name) in books)
                    ActionChip(
                      key: Key('book-$osis'),
                      label: Text(name),
                      onPressed: () => setState(() {
                        _c.text = '$name ';
                        _c.selection = TextSelection.collapsed(offset: _c.text.length);
                      }),
                    ),
                ],
              ),
            ],
            FutureBuilder(
              future: _recent,
              builder: (context, snap) {
                final recent = snap.data ?? const [];
                if (recent.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.recentVerses, style: theme.textTheme.labelMedium),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final r in recent)
                            ActionChip(
                              key: Key('recent-${r.book}-${r.chapter}-${r.verseStart}'),
                              label: Text(formatVerseRef(r, lang)),
                              onPressed: () => Navigator.pop(context, formatVerseRef(r, lang)),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const Key('verseRefOk'),
          onPressed: match == null ? null : () => Navigator.pop(context, _c.text.trim()),
          child: Text(l.ok),
        ),
      ],
    );
  }
}
