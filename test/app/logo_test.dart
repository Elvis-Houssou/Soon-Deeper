import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/logo.dart';
import 'package:soon_deeper/app/theme.dart';

String assetOf(WidgetTester t) => (t.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader as SvgAssetLoader).assetName;

void main() {
  testWidgets('le logo prend la version sombre sur fond sombre', (t) async {
    await t.pumpWidget(MaterialApp(theme: buildDarkTheme(), home: const SdLogo()));
    expect(assetOf(t), 'assets/brand/logo-symbole-sombre.svg');
    await t.pumpWidget(MaterialApp(theme: buildLightTheme(), home: const SdLogo()));
    await t.pumpAndSettle(); // the theme change animates
    expect(assetOf(t), 'assets/brand/logo-symbole-clair.svg');
  });

  testWidgets('le logo avec le nom écrit « soon » et « deeper »', (t) async {
    await t.pumpWidget(MaterialApp(home: const SdLogo(wordmark: true)));
    expect(find.text('soon'), findsOneWidget);
    expect(find.text('deeper'), findsOneWidget);
  });

  testWidgets('la goutte est complète tout de suite sans animations', (t) async {
    await t.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Center(child: AnimatedDrop()),
      ),
    );
    await t.pump();
    final p = t.widget<CustomPaint>(find.descendant(of: find.byType(AnimatedDrop), matching: find.byType(CustomPaint)));
    expect((p.painter! as DropPainter).outline, 1);
    expect((p.painter! as DropPainter).waves, 1);
  });

  testWidgets('la goutte se dessine puis s’arrête', (t) async {
    await t.pumpWidget(const Center(child: AnimatedDrop()));
    DropPainter painter() => t
        .widget<CustomPaint>(find.descendant(of: find.byType(AnimatedDrop), matching: find.byType(CustomPaint)))
        .painter! as DropPainter;
    await t.pump(const Duration(milliseconds: 500));
    expect(painter().outline, inExclusiveRange(0, 1));
    await t.pumpAndSettle();
    expect(painter().outline, 1);
    expect(painter().waves, 1);
  });
}
