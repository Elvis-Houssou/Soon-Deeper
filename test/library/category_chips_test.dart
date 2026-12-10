import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/library/library_controller.dart';
import 'package:soon_deeper/library/note_card.dart';

import '../helpers.dart';

/// Méditations > {Paix, Foi}, Enseignements, theme Espérance, speaker Past. Jean.
Future<({Widget app, String med})> seeded(WidgetTester t) async {
  final app = testApp(locale: const Locale('fr'));
  final tax = containerOf(app).read(taxonomyRepositoryProvider);
  late String med;
  await t.runAsync(() async {
    med = await tax.addCategory('Méditations');
    await tax.addCategory('Paix', parentId: med);
    await tax.addCategory('Foi', parentId: med);
    await tax.addCategory('Enseignements');
    await tax.addTheme('Espérance');
    await tax.addSpeaker('Past. Jean');
  });
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  return (app: app, med: med);
}

NoteFilter filterOf(Widget app) => containerOf(app).read(libraryFilterProvider);

void main() {
  testWidgets('les pastilles montrent les catégories principales', (t) async {
    await seeded(t);
    expect(find.text('Toutes'), findsOneWidget);
    expect(find.text('Méditations'), findsOneWidget);
    expect(find.text('Enseignements'), findsOneWidget);
    expect(find.text('Paix'), findsNothing);
  });

  testWidgets('toucher une catégorie à sous-catégories descend d’un niveau', (t) async {
    final s = await seeded(t);
    await t.tap(find.text('Méditations'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('chipBack')), findsOneWidget);
    expect(find.text('Tout Méditations'), findsOneWidget);
    expect(find.text('Paix'), findsOneWidget);
    expect(find.text('Foi'), findsOneWidget);
    expect(filterOf(s.app).categoryId, s.med);
  });

  testWidgets('la pastille retour remonte', (t) async {
    final s = await seeded(t);
    await t.tap(find.text('Méditations'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('chipBack')));
    await t.pumpAndSettle();
    expect(find.text('Paix'), findsNothing);
    expect(filterOf(s.app).isEmpty, isTrue);
  });

  testWidgets('un filtre de thème s’affiche avec une croix qui l’enlève', (t) async {
    final s = await seeded(t);
    containerOf(s.app).read(libraryFilterProvider.notifier).select(const NoteFilter(themeId: 'x'), title: 'Espérance');
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('chipClear')), matching: find.text('Espérance')), findsOneWidget);
    await t.tap(find.byKey(const Key('chipClear')));
    await t.pumpAndSettle();
    expect(filterOf(s.app).isEmpty, isTrue);
  });

  testWidgets('Parcourir ouvre tout le rangement', (t) async {
    await seeded(t);
    await t.tap(find.byKey(const Key('browse')));
    await t.pumpAndSettle();
    expect(find.text('Espérance'), findsOneWidget);
    expect(find.text('Past. Jean'), findsOneWidget);
  });

  testWidgets('une note Abysse a une carte sombre au texte clair', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final id = await seedNote(app, title: 'Nuit', plainText: 'Psaume 139');
    await t.runAsync(() => containerOf(app).read(noteRepositoryProvider).setPaper(id, Paper.abyss));
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    final card = find.byType(NoteCard);
    final box = t.widget<Material>(find.descendant(of: card, matching: find.byKey(const Key('cardSurface'))));
    expect(box.color, const Color(0xFF0B1530));
    final title = t.widget<Text>(find.descendant(of: card, matching: find.text('Nuit')));
    expect(title.style?.color, const Color(0xFFE8EEF2));
  });
}
