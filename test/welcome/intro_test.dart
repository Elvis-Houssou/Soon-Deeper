import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/library/library_screen.dart';
import 'package:soon_deeper/welcome/intro_screen.dart';

import '../helpers.dart';

Widget withIntro() => testApp(locale: const Locale('fr'), overrides: [showIntroProvider.overrideWithValue(true)]);

void main() {
  testWidgets('l’intro mène à la bibliothèque', (t) async {
    await t.pumpWidget(withIntro());
    await t.pump();
    expect(find.byType(IntroScreen), findsOneWidget);
    expect(find.byType(LibraryScreen), findsNothing);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  testWidgets('toucher passe l’intro', (t) async {
    await t.pumpWidget(withIntro());
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byType(IntroScreen));
    await t.pumpAndSettle();
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  testWidgets('animations réduites : pas d’intro', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(withIntro());
    await t.pumpAndSettle();
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  testWidgets('les mots de l’intro sont sur une surface (pas de soulignement de secours)', (t) async {
    await t.pumpWidget(withIntro());
    await t.pump(const Duration(milliseconds: 1500));
    final onSurface = find.ancestor(of: find.text('deeper'), matching: find.byType(Material)).evaluate().isNotEmpty;
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(onSurface, isTrue);
  });
}
