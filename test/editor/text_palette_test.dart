import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

Editor editorOf(WidgetTester t) => t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor;

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key(key)));
}

Future<void> newNoteWith(WidgetTester t, String text) async {
  await t.pumpWidget(testApp(locale: const Locale('fr')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
  await typeInBody(t, text);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('mode-text')));
  await t.pumpAndSettle();
}

void selectInFirst(WidgetTester t, int from, int to) {
  final ed = editorOf(t);
  final id = ed.context.document.first.id;
  ed.execute([
    ChangeSelectionRequest(
      DocumentSelection(
        base: DocumentPosition(
          nodeId: id,
          nodePosition: TextNodePosition(offset: from),
        ),
        extent: DocumentPosition(
          nodeId: id,
          nodePosition: TextNodePosition(offset: to),
        ),
      ),
      SelectionChangeType.expandSelection,
      SelectionReason.userInteraction,
    ),
  ]);
}

AttributedText firstText(WidgetTester t) => (editorOf(t).context.document.first as TextNode).text;

void main() {
  testWidgets('la palette applique le gras et la couleur du surligneur', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await newNoteWith(t, 'la paix');
    selectInFirst(t, 3, 7);
    await t.pump();
    await tapKey(t, 'bold');
    await t.pump();
    expect(firstText(t).getAllAttributionsAt(4), contains(boldAttribution));
    await tapKey(t, 'highlighter');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('color-FF8A6B')));
    await t.pumpAndSettle();
    expect(
      firstText(t).getAllAttributionsAt(4).whereType<BackgroundColorAttribution>().single.color,
      const Color(0xFFFF8A6B),
    );
    await unmountApp(t);
  });

  testWidgets('style rapide Prière : encadré avec 🙏', (t) async {
    await newNoteWith(t, 'Seigneur, garde mon cœur');
    await tapKey(t, 'quick-prayer');
    await t.pumpAndSettle();
    expect(editorOf(t).context.document.first.getMetadataValue('sdStyle'), 'prayer');
    expect(find.text('🙏'), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets('téléphone : le panneau Texte tient sans débordement', (t) async {
    t.view.physicalSize = const Size(375, 812);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await newNoteWith(t, 'x');
    expect(find.byKey(const Key('textPalette')), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.byKey(const Key('frame')));
    await t.pumpAndSettle();
    expect(t.getRect(find.byKey(const Key('frame'))).right, lessThanOrEqualTo(375));
    await unmountApp(t);
  });
}
