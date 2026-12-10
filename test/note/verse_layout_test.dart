import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/editor/quick_styles.dart';
import 'package:soon_deeper/editor/verse_block.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

Editor editorOf(WidgetTester t) => t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor;

/// A note with a verse block 'v' then a paragraph 'p'; opened, caret in 'p'.
Future<Widget> openVerseNote(WidgetTester t, {Map<String, Object> extra = const {}, String? inkJson}) async {
  t.view.physicalSize = const Size(420, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(locale: const Locale('fr'));
  final doc = MutableDocument(
    nodes: [
      ParagraphNode(
        id: 'v',
        text: AttributedText('Et la paix de Dieu'),
        metadata: {
          'blockType': verseAttribution,
          'refText': 'Phil 4:7',
          'book': 'PHP',
          'chapter': 4,
          'verseStart': 7,
          ...extra,
        },
      ),
      ParagraphNode(id: 'p', text: AttributedText('Suite')),
    ],
  );
  final repo = containerOf(app).read(noteRepositoryProvider);
  final id = (await t.runAsync(() async {
    final id = await repo.createNote();
    await repo.saveContent(
      id,
      title: 'Paix',
      plainText: plainTextOf(doc),
      documentJson: documentToJson(doc),
      inkJson: inkJson,
    );
    return id;
  }))!;
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  await openNote(t, id);
  await tapAtText(t, find.text('Suite', findRichText: true).first);
  return app;
}

/// Taps the editor at [f]'s center, then waits out the double-tap window.
Future<void> tapAtText(WidgetTester t, Finder f) async {
  await t.tapAt(t.getCenter(f));
  await t.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
  await t.pumpAndSettle();
}

String? caretNode(WidgetTester t) => editorOf(t).context.composer.selection?.extent.nodeId;
String vId(WidgetTester t) => editorOf(t).context.document.first.id;
String pId(WidgetTester t) => editorOf(t).context.document.last.id;

void main() {
  testWidgets('toucher la référence du verset place le curseur dans le verset', (t) async {
    await openVerseNote(t);
    expect(caretNode(t), pId(t));
    await tapAtText(t, find.textContaining('PHILIPPIENS 4:7').first);
    expect(caretNode(t), vId(t));
    await unmountApp(t);
  });

  testWidgets('largeur ½ : le verset prend la moitié de la page', (t) async {
    await openVerseNote(t);
    final full = t.getSize(find.byType(VerseComponent)).width;
    setVerseLayout(editorOf(t), vId(t), width: .5);
    await t.pumpAndSettle();
    final box = t.getRect(find.byKey(Key('verseBox-${vId(t)}')));
    expect(box.width, closeTo(full / 2, 2));
    await unmountApp(t);
  });

  testWidgets('taille et position enregistrées dans le bloc', (t) async {
    await openVerseNote(t);
    setVerseLayout(editorOf(t), vId(t), scale: .8, align: 'end');
    await t.pumpAndSettle();
    final v = editorOf(t).context.document.getNodeById(vId(t))!;
    expect(v.getMetadataValue('verseScale'), .8);
    expect(v.getMetadataValue('verseAlign'), 'end');
    await unmountApp(t);
  });

  testWidgets('le panneau du verset propose taille et place', (t) async {
    await openVerseNote(t);
    await tapAtText(t, find.textContaining('PHILIPPIENS 4:7').first);
    await t.tap(find.byKey(const Key('verseStyleButton')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('verseWidth-50')), 200, scrollable: find.byType(Scrollable).last);
    await t.tap(find.byKey(const Key('verseWidth-50')));
    await t.pumpAndSettle();
    expect(editorOf(t).context.document.getNodeById(vId(t))!.getMetadataValue('verseWidth'), .5);
    await unmountApp(t);
  });
}
