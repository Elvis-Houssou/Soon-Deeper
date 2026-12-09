import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('note sans titre : la première ligne sert de titre', (t) async {
    final app = testApp(locale: const Locale('fr'));
    await seedNote(app, title: '', plainText: 'Venez à moi, vous tous');
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    expect(find.text('Sans titre'), findsNothing);
    expect(find.text('Venez à moi, vous tous'), findsWidgets);
  });

  testWidgets('note vide affichée « Sans titre »', (t) async {
    final app = testApp(locale: const Locale('fr'));
    await seedNote(app, title: '', plainText: '');
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    expect(find.text('Sans titre'), findsOneWidget);
  });

  testWidgets('toucher un verset de l’index filtre les notes', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final app = testApp(locale: const Locale('fr'));
    await seedNote(app, title: 'Vainqueurs', plainText: 'Romains 8:37');
    await seedNote(app, title: 'Amour', plainText: 'Jean 3:16');
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await t.tap(find.text('Romains 8'));
    await t.pumpAndSettle();
    expect(find.text('Vainqueurs'), findsOneWidget);
    expect(find.text('Amour'), findsNothing);
  });

  testWidgets('bibliothèque vide : message d’accueil', (t) async {
    await t.pumpWidget(testApp(locale: const Locale('fr')));
    await t.pumpAndSettle();
    expect(find.textContaining('Touchez + pour commencer'), findsOneWidget);
  });

  testWidgets('écran étroit : le rangement est dans le tiroir', (t) async {
    final app = testApp(locale: const Locale('fr'));
    await seedNote(app, title: 'Amour', plainText: 'Jean 3:16');
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    expect(find.text('Jean 3'), findsNothing);
    await t.tap(find.byIcon(Icons.menu));
    await t.pumpAndSettle();
    expect(find.text('Jean 3'), findsOneWidget);
  });
}
