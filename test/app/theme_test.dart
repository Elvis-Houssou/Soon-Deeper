import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/theme.dart';

void main() {
  test('icônes de la barre d’état lisibles : sombres en clair, claires en sombre', () {
    expect(buildLightTheme().appBarTheme.systemOverlayStyle, SystemUiOverlayStyle.dark);
    expect(buildDarkTheme().appBarTheme.systemOverlayStyle, SystemUiOverlayStyle.light);
  });

  test('les encres proposent le blanc en deuxième', () {
    expect(SdColors.inks.length, 10);
    expect(SdColors.inks[1], const Color(0xFFFFFFFF));
  });

  test('transitions de page en axe partagé', () {
    final b = buildLightTheme().pageTransitionsTheme.builders;
    for (final p in [TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.windows, TargetPlatform.macOS]) {
      expect(b[p], isA<SharedAxisPageTransitionsBuilder>(), reason: '$p');
    }
  });

  test('panneaux arrondis à 28', () {
    final shape = buildLightTheme().bottomSheetTheme.shape as RoundedRectangleBorder;
    expect(shape.borderRadius, const BorderRadius.vertical(top: Radius.circular(28)));
  });

  testWidgets('sdDur coupe les animations quand le système le demande', (t) async {
    late Duration on, off;
    await t.pumpWidget(Builder(builder: (ctx) {
      on = sdDur(ctx, SdMotion.sheet);
      return MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(builder: (ctx2) {
          off = sdDur(ctx2, SdMotion.sheet);
          return const SizedBox();
        }),
      );
    }));
    expect(on, SdMotion.sheet);
    expect(off, Duration.zero);
  });
}
