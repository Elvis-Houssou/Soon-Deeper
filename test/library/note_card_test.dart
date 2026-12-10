import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/l10n/app_localizations.dart';
import 'package:soon_deeper/library/note_card.dart';
import 'package:soon_deeper/verses/verse_ref.dart';

void main() {
  testWidgets('carte étroite avec étiquettes : le résumé finit par « … », jamais coupé au milieu d’une ligne', (
    t,
  ) async {
    final note = NoteSummary(
      id: 'n',
      title: 'gtuio',
      excerpt: 'Que la paix de Christ règne dans vos cœurs. ' * 8,
      updatedAt: DateTime(2026, 12, 10),
      verses: const [VerseRef('COL', 3, 15), VerseRef('JHN', 3, 16)],
      themeNames: const ['Paix'],
    );
    for (final h in [190.0, 215.0, 260.0]) {
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: SizedBox(width: 170, height: h, child: NoteCard(note)),
          ),
        ),
      );
      await t.pumpAndSettle();
      // No room for one whole line: no summary rather than a half line.
      if (find.text(note.excerpt).evaluate().isEmpty) continue;
      final text = t.renderObject<RenderParagraph>(find.text(note.excerpt));
      // Height the shown lines need, against the height the card gives them.
      final needed = text.getMaxIntrinsicHeight(text.size.width);
      expect(needed, lessThanOrEqualTo(text.size.height + .5), reason: 'h $h needs $needed, gets ${text.size.height}');
    }
  });
}
