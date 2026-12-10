import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/app.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';
import 'insert_test_helpers.dart';

void main() {
  testWidgets('palette dans l’ordre de la maquette', (t) async {
    await openInsert(t, appWithPhoto(null));
    double x(String k) => t.getCenter(find.byKey(Key(k))).dx;
    final keys = ['photo', 'sticker', 'box', 'separator', 'verse', 'speaker', 'link'];
    for (var i = 1; i < keys.length; i++) {
      expect(x('insert-${keys[i]}'), greaterThan(x('insert-${keys[i - 1]}')));
    }
    final modes = ['text', 'stylus', 'insert', 'page'];
    for (var i = 1; i < modes.length; i++) {
      expect(x('mode-${modes[i]}'), greaterThan(x('mode-${modes[i - 1]}')));
    }
    await unmountApp(t);
  });

  testWidgets('photo insérée, enregistrée, rouverte', (t) async {
    final photo = (await t.runAsync(() => pngFile(400, 300)))!;
    final app = appWithPhoto(photo);
    await openInsert(t, app);
    final id = noteIdOf(t);
    await tapWithIo(t, 'insert-photo');
    final item = inkOf(t).layer.items.single;
    expect(item.kind, PageItemKind.image);
    expect(item.rect.width / item.rect.height, closeTo(400 / 300, 0.01));
    expect(find.byKey(Key('item-${item.id}')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 700));
    await settleIo(t);
    final saved = inkFromJson((await savedNote(t, app, id)).inkJson);
    expect(saved.items.single.ref, item.ref);
    expect(containerOf(app).read(imageStoreProvider).fileFor(item.ref).existsSync(), isTrue);
    // Close the note (go replaces the stack), then open it again from the database.
    containerOf(app).read(routerProvider).go('/');
    await t.pumpAndSettle();
    expect(find.byKey(Key('item-${item.id}')), findsNothing);
    containerOf(app).read(routerProvider).go('/note/$id');
    await settleIo(t);
    expect(find.byKey(Key('item-${item.id}')), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets('autocollant colombe', (t) async {
    await openInsert(t, appWithPhoto(null));
    await tapKey(t, 'insert-sticker');
    await tapKey(t, 'sticker-dove');
    final item = inkOf(t).layer.items.single;
    expect((item.kind, item.ref, item.rect.size), (PageItemKind.sticker, 'dove', const Size(96, 96)));
    await unmountApp(t);
  });

  testWidgets('verset inséré devient un bloc verset, curseur dans son texte', (t) async {
    await openInsert(t, appWithPhoto(null));
    await tapKey(t, 'insert-verse');
    await t.enterText(find.byKey(const Key('verseRefField')), 'Jean 3:16');
    await t.pumpAndSettle();
    await tapKey(t, 'verseRefOk');
    final ed = editorOf(t);
    final verse = ed.context.document.firstWhere((n) => n.getMetadataValue('blockType') == verseAttribution);
    expect((verse.getMetadataValue('refText'), verse.getMetadataValue('chapter')), ('Jean 3:16', 3));
    expect(ed.context.composer.selection?.extent.nodeId, verse.id);
    await unmountApp(t);
  });

  testWidgets('verset : référence invalide, OK grisé', (t) async {
    await openInsert(t, appWithPhoto(null));
    await tapKey(t, 'insert-verse');
    await t.enterText(find.byKey(const Key('verseRefField')), 'bonjour');
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byKey(const Key('verseRefOk'))).onPressed, isNull);
    await unmountApp(t);
  });

  testWidgets('orateur ajouté à la note', (t) async {
    final app = appWithPhoto(null);
    await openInsert(t, app);
    final id = noteIdOf(t);
    await tapKey(t, 'insert-speaker');
    await tapKey(t, 'speakerNew');
    await t.enterText(find.byType(TextField).last, 'Past. Jean K.');
    await tapKey(t, 'speakerNameOk');
    await settleIo(t);
    expect(plainTextOf(editorOf(t).context.document), contains('🎙 Past. Jean K.'));
    final speakers = (await t.runAsync(() => containerOf(app).read(taxonomyRepositoryProvider).watchSpeakers().first))!;
    final jean = speakers.singleWhere((s) => s.name == 'Past. Jean K.');
    expect((await savedNote(t, app, id)).speakerIds, contains(jean.id));
    await unmountApp(t);
  });

  testWidgets('lien vers une note', (t) async {
    final app = appWithPhoto(null);
    final target = (await t.runAsync(() async {
      final repo = containerOf(app).read(noteRepositoryProvider);
      final id = await repo.createNote();
      await repo.saveContent(id, title: 'Cible', plainText: 'x');
      return id;
    }))!;
    await openInsert(t, app);
    await tapKey(t, 'insert-link');
    await t.enterText(find.byKey(const Key('linkSearch')), 'cib');
    await t.pumpAndSettle();
    await tapKey(t, 'linkTarget-$target');
    final node = editorOf(t).context.document
        .firstWhere((n) => n is TextNode && n.text.toPlainText().contains('Cible'));
    final span = (node as TextNode).text.getAttributionSpansByFilter((a) => a is LinkAttribution).single;
    expect(noteIdFromLink((span.attribution as LinkAttribution).plainTextUri), target);
    await unmountApp(t);
  });

  testWidgets('encadré et séparateur insérés', (t) async {
    await openInsert(t, appWithPhoto(null));
    await tapKey(t, 'insert-box');
    await t.tap(find.byKey(const Key('mode-insert')));
    await t.pumpAndSettle();
    await tapKey(t, 'insert-separator');
    await tapKey(t, 'separator-wave');
    final doc = editorOf(t).context.document;
    expect(doc.any((n) => n.getMetadataValue('sdFrame') == true), isTrue);
    expect(doc.whereType<HorizontalRuleNode>().single.getMetadataValue('sepStyle'), 'wave');
    await unmountApp(t);
  });
}
