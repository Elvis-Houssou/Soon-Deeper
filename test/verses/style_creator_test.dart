import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/app.dart';
import 'package:soon_deeper/verses/verse_style.dart';
import 'package:soon_deeper/verses/verse_view.dart';

import '../helpers.dart';

VerseStyle preview(WidgetTester t) => t
    .widget<VerseView>(find.descendant(of: find.byKey(const Key('stylePreview')), matching: find.byType(VerseView)))
    .style;

Future<void> tapIn(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<Widget> openCreator(WidgetTester t) async {
  t.view.physicalSize = const Size(1280, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(locale: const Locale('fr'));
  await t.pumpWidget(app);
  await goTo(t, '/styles/new');
  return app;
}

/// Drift streams need real async inside testWidgets.
Future<List<VerseStyle>> customStyles(WidgetTester t, Widget app) async =>
    (await t.runAsync(() => containerOf(app).read(verseStyleRepositoryProvider).watchCustomStyles().first))!;

void main() {
  testWidgets('les réglages transforment l’aperçu en direct', (t) async {
    await openCreator(t);
    await tapIn(t, find.text('Bulle'));
    await tapIn(t, find.byKey(const Key('color-A99BE6')));
    await tapIn(t, find.text('Badge'));
    await tapIn(t, find.text('🕊'));
    await tapIn(t, find.text('Incliné'));
    final s = preview(t);
    expect(s.base, VerseBase.bubble);
    expect(s.color, const Color(0xFFA99BE6));
    expect(s.refPosition, RefPosition.badge);
    expect(s.icon, '🕊');
    expect(s.effects, {VerseEffect.tilt});
    expect(s.builtin, isNull);
  });

  testWidgets('enregistrer et mettre par défaut', (t) async {
    final app = await openCreator(t);
    await t.enterText(find.byKey(const Key('styleName')), 'Ma colombe');
    await tapIn(t, find.byKey(const Key('styleDefault')));
    await tapIn(t, find.byKey(const Key('saveStyle')));
    final mine = await customStyles(t, app);
    expect(mine.single.name, 'Ma colombe');
    expect(containerOf(app).read(settingsProvider).defaultVerseStyleId, mine.single.id);
  });

  testWidgets('supprimer un style demande confirmation et remet le défaut', (t) async {
    final app = await openCreator(t);
    await t.enterText(find.byKey(const Key('styleName')), 'Ma colombe');
    await tapIn(t, find.byKey(const Key('styleDefault')));
    await tapIn(t, find.byKey(const Key('saveStyle')));
    await goTo(t, '/settings');
    await tapIn(t, find.byKey(const Key('myVerseStyles')));
    await tapIn(t, find.byKey(const Key('deleteStyle-0')));
    expect(find.textContaining('Supprimer'), findsWidgets);
    expect(await customStyles(t, app), hasLength(1));
    await tapIn(t, find.byKey(const Key('confirmDelete')));
    expect(await customStyles(t, app), isEmpty);
    expect(containerOf(app).read(settingsProvider).defaultVerseStyleId, 'surligne');
  });

  testWidgets('partir d’un style intégré crée un style personnel, l’intégré ne change pas', (t) async {
    t.view.physicalSize = const Size(1280, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final app = testApp(locale: const Locale('fr'));
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    containerOf(app)
        .read(routerProvider)
        .push('/styles/new', extra: builtinVerseStyles.firstWhere((s) => s.id == 'parchemin'));
    await t.pumpAndSettle();
    expect(preview(t).font, 'Cormorant Garamond');
    await tapIn(t, find.byKey(const Key('saveStyle')));
    final mine = await customStyles(t, app);
    expect(mine.single.builtin, isNull);
    expect(mine.single.font, 'Cormorant Garamond');
    expect(builtinVerseStyles, hasLength(12));
    expect(builtinVerseStyles.firstWhere((s) => s.id == 'parchemin').builtin, 'parchemin');
  });

  testWidgets('modifier un style personnel le met à jour', (t) async {
    final app = await openCreator(t);
    await t.enterText(find.byKey(const Key('styleName')), 'Avant');
    await tapIn(t, find.byKey(const Key('saveStyle')));
    final id = (await customStyles(t, app)).single.id;
    await goTo(t, '/styles/$id');
    await t.enterText(find.byKey(const Key('styleName')), 'Après');
    await tapIn(t, find.byKey(const Key('saveStyle')));
    expect((await customStyles(t, app)).single.name, 'Après');
  });
}
