import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/note/note_screen.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

MutableDocument withLink(String targetId) => MutableDocument(
  nodes: [
    ParagraphNode(
      id: 'p',
      text: AttributedText('Lire Cible demain')
        ..addAttribution(LinkAttribution.fromUri(Uri.parse(noteLinkUrl(targetId))), const SpanRange(5, 9)),
    ),
  ],
);

Future<void> caretAt(WidgetTester t, int offset) async {
  final ed = t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor;
  final node = ed.context.document.first;
  ed.execute([
    ChangeSelectionRequest(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: node.id,
          nodePosition: TextNodePosition(offset: offset),
        ),
      ),
      SelectionChangeType.placeCaret,
      SelectionReason.userInteraction,
    ),
  ]);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('lien vers une note : la puce l’ouvre', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final repo = containerOf(app).read(noteRepositoryProvider);
    final ids = (await t.runAsync(() async {
      final target = await repo.createNote();
      await repo.saveContent(target, title: 'Cible', plainText: 'contenu');
      return (target, await seedRichNote(app, title: 'Source', document: withLink(target)));
    }))!;
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await openNote(t, ids.$2);
    expect(find.byKey(const Key('openLink')), findsNothing);
    await caretAt(t, 7);
    expect(find.descendant(of: find.byKey(const Key('openLink')), matching: find.text('Cible')), findsOneWidget);
    await t.tap(find.byKey(const Key('openLink')));
    await t.pumpAndSettle();
    expect(t.widget<NoteScreen>(find.byType(NoteScreen).last).noteId, ids.$1);
    await unmountApp(t);
  });

  testWidgets('lien vers une note en corbeille : « Note introuvable »', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final repo = containerOf(app).read(noteRepositoryProvider);
    final source = (await t.runAsync(() async {
      final target = await repo.createNote();
      await repo.saveContent(target, title: 'Cible', plainText: 'contenu');
      await repo.trashNote(target);
      return seedRichNote(app, title: 'Source', document: withLink(target));
    }))!;
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await openNote(t, source);
    await caretAt(t, 6);
    expect(
      find.descendant(of: find.byKey(const Key('openLink')), matching: find.text('Note introuvable')),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('openLink')));
    await t.pumpAndSettle();
    expect(find.byType(NoteScreen), findsOneWidget);
    await unmountApp(t);
  });
}
