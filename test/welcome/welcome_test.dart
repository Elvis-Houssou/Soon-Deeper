import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/app/logo.dart';
import 'package:soon_deeper/library/library_screen.dart';

import '../helpers.dart';
import '../insert/insert_test_helpers.dart';

Future<Widget> firstLaunch(WidgetTester t, {Locale? locale}) async {
  t.view.physicalSize = const Size(900, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(locale: locale ?? const Locale('fr'), onboarded: false);
  await t.pumpWidget(app);
  // The very first frame is already the welcome screen.
  expect(find.byType(LibraryScreen), findsNothing);
  expect(find.byKey(const Key('welcomePage-0')), findsOneWidget);
  await t.pumpAndSettle();
  return app;
}

Future<void> next(WidgetTester t) async {
  await t.tap(find.byKey(const Key('welcomeNext')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('l’accueil montre la goutte et le nom', (t) async {
    await firstLaunch(t);
    expect(find.byType(AnimatedDrop), findsOneWidget);
    expect(find.text('deeper'), findsOneWidget);
  });

  testWidgets('premier lancement : accueil puis bibliothèque', (t) async {
    final app = await firstLaunch(t);
    expect(find.text('Écrivez librement'), findsOneWidget);
    // Light status bar icons over the dark gradient.
    expect(
      find.byWidgetPredicate(
        (w) => w is AnnotatedRegion<SystemUiOverlayStyle> && w.value.statusBarIconBrightness == Brightness.light,
      ),
      findsWidgets,
    );
    await next(t);
    expect(find.text('Vos versets reconnus'), findsOneWidget);
    await next(t);
    expect(find.text('Tout retrouver'), findsOneWidget);
    await next(t);
    expect(find.byKey(const Key('welcomePage-3')), findsOneWidget);
    await tapWithIo(t, 'welcomeStart');
    expect(find.byType(LibraryScreen), findsOneWidget);
    expect(containerOf(app).read(settingsProvider).onboarded, isTrue);
    expect((await t.runAsync(SharedPreferences.getInstance))!.getBool('onboarded'), isTrue);
    await unmountApp(t);
  });

  testWidgets('Passer mène aux préférences', (t) async {
    await firstLaunch(t);
    await t.tap(find.byKey(const Key('welcomeSkip')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('welcomePage-3')), findsOneWidget);
    expect(find.text('Vos préférences'), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets("la langue choisie s'applique tout de suite", (t) async {
    final app = await firstLaunch(t, locale: const Locale('fr'));
    await t.tap(find.byKey(const Key('welcomeSkip')));
    await t.pumpAndSettle();
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    expect(find.text('Your preferences'), findsOneWidget);
    await t.tap(find.text('Dark'));
    await t.pumpAndSettle();
    expect(containerOf(app).read(settingsProvider).themeMode, ThemeMode.dark);
    await tapWithIo(t, 'welcomeStart');
    expect(Theme.of(t.element(find.byType(LibraryScreen))).brightness, Brightness.dark);
    await unmountApp(t);
  });

  testWidgets("papier par défaut choisi à l'accueil", (t) async {
    final app = await firstLaunch(t);
    await t.tap(find.byKey(const Key('welcomeSkip')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('defaultPaper-lined')));
    await t.pumpAndSettle();
    await tapWithIo(t, 'welcomeStart');
    await tapWithIo(t, 'newNote');
    final notes = await t.runAsync(
      () => containerOf(app).read(noteRepositoryProvider).watchNotes(const NoteFilter()).first,
    );
    final note = await t.runAsync(() => containerOf(app).read(noteRepositoryProvider).getNote(notes!.single.id));
    expect(note!.paper, Paper.lined);
    await unmountApp(t);
  });
}
