import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';
import 'insert_test_helpers.dart';

Future<Widget> withPhoto(WidgetTester t) async {
  final photo = await t.runAsync(() => pngFile(400, 300));
  final app = appWithPhoto(photo);
  await openInsert(t, app, w: 420, h: 900);
  await tapWithIo(t, 'insert-photo');
  // The file copy is real IO: under a loaded test run it can take longer than one settle.
  for (var i = 0; i < 20 && inkOf(t).layer.items.isEmpty; i++) {
    await settleIo(t);
  }
  inkOf(t).selectItem(inkOf(t).layer.items.single.id);
  await t.pumpAndSettle();
  return app;
}

DocumentNode? imageBlock(WidgetTester t) =>
    editorOf(t).context.document.where((n) => n.getMetadataValue('blockType') == imageAttribution).firstOrNull;
List<PageItem> images(WidgetTester t) => inkOf(t).layer.items.where((i) => i.kind == PageItemKind.image).toList();

void main() {
  testWidgets('à gauche : l’image devient un bloc et le texte se place à sa droite', (t) async {
    final app = await withPhoto(t);
    await tapKey(t, 'imgLayout-left');
    expect(images(t), isEmpty);
    final b = imageBlock(t)!;
    expect(b.getMetadataValue('imgLayout'), 'left');
    final pic = t.getRect(find.byKey(Key('imageBlockPic-${b.id}')));
    final text = t.getRect(find.byKey(Key('imageBlockText-${b.id}')));
    expect(text.left, greaterThanOrEqualTo(pic.right));
    expect(pic.width, closeTo(t.getRect(find.byKey(Key('imageBlock-${b.id}'))).width * .4, 2));
    final id = noteIdOf(t);
    await unmountApp(t);
    expect((await savedNote(t, app, id)).documentJson, contains('"imgLayout":"left"'));
  });

  testWidgets('dans le texte, puis devant : redevient un objet libre', (t) async {
    await withPhoto(t);
    await tapKey(t, 'imgLayout-inline');
    final b = imageBlock(t)!;
    expect(b.getMetadataValue('imgLayout'), 'inline');
    await tapKey(t, 'imageBlockMenu');
    await tapKey(t, 'imgLayout-front');
    expect(imageBlock(t), isNull);
    expect(images(t).single.behind, isFalse);
    await unmountApp(t);
  });

  testWidgets('derrière : l’image passe sous le texte', (t) async {
    await withPhoto(t);
    await tapKey(t, 'imgLayout-behind');
    final i = images(t).single;
    expect(i.behind, isTrue);
    await tapKey(t, 'mode-text');
    expect(find.descendant(of: find.byKey(const Key('behindItems')), matching: find.byKey(Key('item-${i.id}'))), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets('une image en bloc n’est jamais effacée du stockage', (t) async {
    final app = await withPhoto(t);
    final name = images(t).single.ref;
    await tapKey(t, 'imgLayout-right');
    await unmountApp(t);
    final refs = await t.runAsync(() => containerOf(app).read(noteRepositoryProvider).allImageRefs());
    expect(refs, contains(name));
  });
}
