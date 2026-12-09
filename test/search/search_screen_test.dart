import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:soon_deeper/library/note_card.dart';
import 'package:soon_deeper/search/search_screen.dart';

import '../helpers.dart';

void main() {
  testWidgets('la recherche trouve sans accent', (t) async {
    final app = testApp(locale: const Locale('fr'));
    await seedNote(app, title: 'Ésaïe 26', plainText: 'paix parfaite');
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await goTo(t, '/search');
    await t.enterText(find.byType(TextField), 'esaie');
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    // The title is also a detected verse, so the card shows it twice.
    final card = find.descendant(of: find.byType(SearchScreen), matching: find.byType(NoteCard));
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Ésaïe 26')), findsWidgets);
  });
}
