import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/theme.dart';
import 'package:soon_deeper/verses/verse_style.dart';
import 'package:soon_deeper/verses/verse_view.dart';

Future<void> pumpVerse(
  WidgetTester t,
  VerseStyle style, {
  Brightness b = Brightness.light,
  String text = 'Et la paix de Dieu gardera vos cœurs',
}) => t.pumpWidget(
  MaterialApp(
    theme: b == Brightness.light ? buildLightTheme() : buildDarkTheme(),
    home: Scaffold(
      body: VerseView(style: style, refLabel: 'Philippiens 4:7', text: text),
    ),
  ),
);

VerseStyle builtin(String id) => builtinVerseStyles.firstWhere((s) => s.id == id);

double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

/// WCAG contrast between the main verse text and the surface it sits on.
double verseContrast(WidgetTester t) {
  final text = t.widget<Text>(find.byKey(const Key('verseText')));
  final fg = text.style!.color!;
  final surface = find.byKey(const Key('verseSurface'));
  Color bg;
  if (surface.evaluate().isEmpty) {
    bg = Theme.of(t.element(find.byType(VerseView))).scaffoldBackgroundColor;
  } else {
    final d = (t.widget<DecoratedBox>(surface).decoration as BoxDecoration);
    bg = d.color ?? d.gradient!.colors.first;
  }
  final a = _lum(fg), b = _lum(bg);
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

void main() {
  testWidgets('les 12 styles affichent référence et texte', (t) async {
    for (final s in builtinVerseStyles) {
      await pumpVerse(t, s);
      expect(find.textContaining('4:7'), findsWidgets, reason: s.id);
      expect(find.textContaining('ardera'), findsWidgets, reason: s.id);
      expect(t.takeException(), isNull, reason: s.id);
    }
  });

  testWidgets('parchemin : lettrine séparée', (t) async {
    await pumpVerse(t, builtin('parchemin'));
    expect(find.text('E'), findsOneWidget);
  });

  testWidgets('néon en capitales, affiche en mot-clé géant', (t) async {
    await pumpVerse(t, builtin('neon'));
    expect(find.textContaining('LA PAIX'), findsOneWidget);
    await pumpVerse(t, builtin('affiche'), text: 'Paix qui surpasse toute intelligence');
    expect(find.text('Paix'), findsOneWidget);
  });

  testWidgets('mode édition : le widget éditable remplace le texte décoré', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseView(
            style: builtin('neon'),
            refLabel: 'Jean 3:16',
            text: 'x',
            editableText: const Text('ÉDITABLE'),
          ),
        ),
      ),
    );
    expect(find.text('ÉDITABLE'), findsOneWidget);
    expect(find.textContaining('3:16'), findsWidgets);
    expect(find.byKey(const Key('verseText')), findsNothing);
  });

  testWidgets('style personnel : badge, icône, couleur et inclinaison', (t) async {
    final s = builtin('surligne').copyWith(
      id: 'm',
      builtin: () => null,
      base: VerseBase.bubble,
      refPosition: RefPosition.badge,
      icon: '🕊',
      color: const Color(0xFFA99BE6),
      effects: {VerseEffect.tilt},
    );
    await pumpVerse(t, s);
    expect(find.textContaining('🕊'), findsOneWidget);
    expect(find.textContaining('PHILIPPIENS 4:7'), findsOneWidget);
    expect(find.byType(Transform), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('thème clair et sombre : texte toujours lisible (contraste ≥ 3)', (t) async {
    for (final b in Brightness.values) {
      for (final s in builtinVerseStyles) {
        await pumpVerse(t, s, b: b);
        expect(verseContrast(t), greaterThanOrEqualTo(3.0), reason: '${s.id} $b');
      }
    }
  });

  test('verseTextStyle reprend police, taille et italique', () {
    final st = verseTextStyle(builtin('citation'), Brightness.light);
    expect(st.fontFamily, 'Playfair Display');
    expect(st.fontSize, 19);
    expect(st.fontStyle, FontStyle.italic);
    expect(verseTextStyle(builtin('surligne'), Brightness.dark).color, isNot(SdColors.abyss));
  });
}
