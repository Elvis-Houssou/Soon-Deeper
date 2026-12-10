import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/app.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/note/paper_background.dart';

import '../helpers.dart';
import '../insert/insert_test_helpers.dart';

const names = ['blank', 'grid', 'lined', 'dotted', 'parchment', 'abyss', 'dawn', 'photo', 'color'];

Future<void> openPage(WidgetTester t, Widget app) async {
  t.view.physicalSize = const Size(1400, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('mode-page')));
  await t.pumpAndSettle();
}

double titleLuminance(WidgetTester t) =>
    t.widget<TextField>(find.byType(TextField).first).style!.color!.computeLuminance();

Future<void> openSeeded(WidgetTester t, Widget app, Paper paper, {Color? color}) async {
  t.view.physicalSize = const Size(1400, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final id = (await t.runAsync(() async {
    final repo = containerOf(app).read(noteRepositoryProvider);
    final id = await repo.createNote();
    await repo.saveContent(id, title: 'Fond', plainText: 'x');
    await repo.setPaper(id, paper, color: color);
    return id;
  }))!;
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  await openNote(t, id);
  await settleIo(t);
}

void main() {
  testWidgets('palette Page dans l’ordre de la maquette', (t) async {
    await openPage(t, appWithPhoto(null));
    double x(String n) => t.getCenter(find.byKey(Key('paper-$n'))).dx;
    // Two sections: backgrounds, then patterns.
    for (final group in [names.sublist(4), names.sublist(0, 4)]) {
      for (var i = 1; i < group.length; i++) {
        expect(x(group[i]), greaterThan(x(group[i - 1])));
      }
    }
    await unmountApp(t);
  });

  testWidgets('choisir Lignée : enregistré et rouvert', (t) async {
    final app = appWithPhoto(null);
    await openPage(t, app);
    final id = noteIdOf(t);
    await tapWithIo(t, 'paper-lined');
    expect((await savedNote(t, app, id)).paper, Paper.lined);
    containerOf(app).read(routerProvider).go('/');
    await t.pumpAndSettle();
    containerOf(app).read(routerProvider).go('/note/$id');
    await settleIo(t);
    expect(t.widget<PaperBackground>(find.byType(PaperBackground)).paper, Paper.lined);
    await unmountApp(t);
  });

  testWidgets('Abysse en thème clair : texte de la note clair', (t) async {
    await openPage(t, appWithPhoto(null));
    expect(titleLuminance(t), lessThan(0.3));
    await tapWithIo(t, 'paper-abyss');
    expect(titleLuminance(t), greaterThan(0.7));
    final body = t.element(find.byKey(const Key('noteBody')).last);
    expect(Theme.of(body).brightness, Brightness.dark);
    await unmountApp(t);
  });

  testWidgets('couleur unie foncée : texte clair', (t) async {
    await openSeeded(t, appWithPhoto(null), Paper.color, color: const Color(0xFF202020));
    expect(titleLuminance(t), greaterThan(0.7));
    await unmountApp(t);
  });

  testWidgets('couleur unie claire : texte foncé', (t) async {
    await openSeeded(t, appWithPhoto(null), Paper.color, color: const Color(0xFFFFF3C4));
    expect(titleLuminance(t), lessThan(0.3));
    await unmountApp(t);
  });

  testWidgets('Ma photo : fond enregistré, fichier gardé au ménage', (t) async {
    final photo = (await t.runAsync(() => pngFile(300, 200)))!;
    final app = appWithPhoto(photo);
    await openPage(t, app);
    final id = noteIdOf(t);
    await tapWithIo(t, 'paper-photo');
    final saved = await savedNote(t, app, id);
    expect(saved.paper, Paper.photo);
    expect(saved.paperPhoto, isNotNull);
    final deleted = await t.runAsync(() async {
      final c = containerOf(app);
      return c.read(imageStoreProvider).collectGarbage(await c.read(noteRepositoryProvider).allImageRefs());
    });
    expect(deleted, 0);
    expect(containerOf(app).read(imageStoreProvider).fileFor(saved.paperPhoto!).existsSync(), isTrue);
    await unmountApp(t);
  });

  testWidgets('Réglages : fond par défaut parmi cinq papiers', (t) async {
    final app = appWithPhoto(null);
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await goTo(t, '/settings');
    expect(
      find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('defaultPaper-'),
      ),
      findsNWidgets(5),
    );
    await t.tap(find.byKey(const Key('defaultPaper-parchment')));
    await t.pumpAndSettle();
    expect(containerOf(app).read(settingsProvider).defaultPaper, Paper.parchment);
    await unmountApp(t);
  });
}
