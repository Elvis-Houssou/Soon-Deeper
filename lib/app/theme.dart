import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Soon Deeper brand palette (spec §5).
abstract final class SdColors {
  static const abyss = Color(0xFF0B1530);
  static const deep = Color(0xFF0F3B4C);
  static const aqua = Color(0xFF5EE6D0);
  static const teal = Color(0xFF0E7C70);
  static const foam = Color(0xFFF7FAFC);
  static const coral = Color(0xFFFF8A6B);
  static const saffron = Color(0xFFF6B93B);
  static const sage = Color(0xFF8FBF9F);
  static const lilac = Color(0xFFA99BE6);
  static const blue = Color(0xFF2F7CF6);
}

ThemeData buildLightTheme() => _build(
  ColorScheme.fromSeed(
    seedColor: SdColors.teal,
    brightness: Brightness.light,
  ).copyWith(
    primary: SdColors.teal,
    surface: SdColors.foam,
    onSurface: SdColors.abyss,
  ),
);

ThemeData buildDarkTheme() => _build(
  ColorScheme.fromSeed(
    seedColor: SdColors.aqua,
    brightness: Brightness.dark,
  ).copyWith(
    primary: SdColors.aqua,
    onPrimary: SdColors.abyss,
    surface: SdColors.abyss,
  ),
);

ThemeData _build(ColorScheme scheme) {
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Manrope',
    useMaterial3: true,
  );
  TextStyle? outfit(TextStyle? s) => s?.copyWith(fontFamily: 'Outfit');
  final t = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    // Transparent app bars can't infer it: keep status-bar icons readable.
    appBarTheme: base.appBarTheme.copyWith(
      systemOverlayStyle: scheme.brightness == Brightness.light
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
    ),
    textTheme: t.copyWith(
      displayLarge: outfit(t.displayLarge),
      displayMedium: outfit(t.displayMedium),
      displaySmall: outfit(t.displaySmall),
      headlineLarge: outfit(t.headlineLarge),
      headlineMedium: outfit(t.headlineMedium),
      headlineSmall: outfit(t.headlineSmall),
      titleLarge: outfit(t.titleLarge),
      titleMedium: outfit(t.titleMedium),
    ),
  );
}
