import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_model.dart';

import '../helpers.dart';
import 'insert_test_helpers.dart';

Future<String> seedItems(Widget app, List<PageItem> items) async {
  final repo = containerOf(app).read(noteRepositoryProvider);
  final id = await repo.createNote();
  await repo.saveContent(
    id,
    title: 'Objets',
    plainText: '',
    inkJson: inkToJson(InkLayer(items: items, frameWidth: 1000)),
  );
  return id;
}

void main() {
  testWidgets('image lourde décodée à la taille d’affichage', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final app = appWithPhoto(null);
    final id = (await t.runAsync(() async {
      final store = containerOf(app).read(imageStoreProvider);
      final ref = await store.importFile(await pngFile(4000, 3000));
      return seedItems(app, [
        PageItem(id: 'big', kind: PageItemKind.image, ref: ref, rect: const Rect.fromLTWH(10, 10, 300, 225)),
      ]);
    }))!;
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await openNote(t, id);
    final img = t.widget<Image>(find.descendant(of: find.byKey(const Key('item-big')), matching: find.byType(Image)));
    expect((img.image as ResizeImage).width, lessThanOrEqualTo(600));
    await unmountApp(t);
  });

  testWidgets('fichier disparu : cadre « Image introuvable »', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final app = appWithPhoto(null);
    final id = (await t.runAsync(
      () => seedItems(app, [
        const PageItem(id: 'gone', kind: PageItemKind.image, ref: 'absent.jpg', rect: Rect.fromLTWH(10, 10, 200, 100)),
      ]),
    ))!;
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await openNote(t, id);
    expect(find.byKey(const Key('missing-gone')), findsOneWidget);
    expect(find.text('Image introuvable'), findsOneWidget);
    expect(t.takeException(), isNull);
    await unmountApp(t);
  });
}
