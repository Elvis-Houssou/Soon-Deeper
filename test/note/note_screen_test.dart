import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

void main() {
  testWidgets('« + » ouvre une note prête à écrire', (t) async {
    await t.pumpWidget(testApp(locale: const Locale('fr')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('newNote')));
    await t.pumpAndSettle();
    final body = t.widget<SuperEditor>(find.byKey(const Key('noteBody')));
    expect(body.focusNode!.hasFocus, isTrue);
    expect(body.editor.context.composer.selection, isNotNull);
  });

  testWidgets('mise en arrière-plan enregistre le texte', (t) async {
    final app = testApp(locale: const Locale('fr'));
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('newNote')));
    await t.pumpAndSettle();
    await typeInBody(t, 'Psaume 23');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect((await searchIn(app, 'Psaume')).length, 1);
    await unmountApp(t);
  });

  testWidgets('les versets détectés apparaissent en puces', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final id = await seedNote(app, title: 'Paix', plainText: 'Philippiens 4:7');
    await t.pumpWidget(app);
    await openNote(t, id);
    expect(find.widgetWithText(ActionChip, 'Philippiens 4:7'), findsOneWidget);
  });

  testWidgets('quitter une note neuve jamais écrite ne laisse pas de « Sans titre »', (t) async {
    await t.pumpWidget(testApp(locale: const Locale('fr')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('newNote')));
    await t.pumpAndSettle();
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(find.text('Sans titre'), findsNothing);
  });

  testWidgets('fermer la fenêtre (bureau) enregistre le texte', (t) async {
    final app = testApp(locale: const Locale('fr'));
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('newNote')));
    await t.pumpAndSettle();
    await typeInBody(t, 'Psaume 91');
    await t.binding.handleRequestAppExit();
    await t.pump();
    expect((await searchIn(app, 'Psaume')).length, 1);
    await unmountApp(t);
  });

  testWidgets('les puces de versets restent au-dessus du clavier', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final id = await seedNote(app, title: 'Paix', plainText: 'Philippiens 4:7');
    await t.pumpWidget(app);
    await openNote(t, id);
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(t.view.reset);
    await t.pumpAndSettle();
    final chip = t.getRect(find.widgetWithText(ActionChip, 'Philippiens 4:7'));
    final screenH = t.view.physicalSize.height / t.view.devicePixelRatio;
    expect(chip.bottom, lessThanOrEqualTo(screenH - 300 / t.view.devicePixelRatio));
  });

  testWidgets('une note du Plan 1 s’ouvre intacte et garde son texte après modification', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final id = await seedNote(app, title: 'Paix', plainText: 'Ligne 1\nLigne 2');
    await t.pumpWidget(app);
    await openNote(t, id);
    expect(find.text('Ligne 1', findRichText: true), findsOneWidget);
    await typeInBody(t, ' ajout');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    final n = await containerOf(app).read(noteRepositoryProvider).getNote(id);
    expect(n!.plainText, 'Ligne 1\nLigne 2 ajout');
    expect(n.documentJson, isNotNull);
    await unmountApp(t);
  });
}
