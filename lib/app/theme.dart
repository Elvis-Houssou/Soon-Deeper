import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Soon Deeper brand palette (docs/brand/tokens.json).
abstract final class SdColors {
  static const abyss = Color(0xFF0B1530);
  static const deep = Color(0xFF0F3B4C);
  static const aqua = Color(0xFF5EE6D0);
  static const teal = Color(0xFF0E7C70);
  static const foam = Color(0xFFF7FAFC);
  static const white = Color(0xFFFFFFFF);
  static const coral = Color(0xFFFF8A6B);
  static const saffron = Color(0xFFF6B93B);
  static const sage = Color(0xFF8FBF9F);
  static const lilac = Color(0xFFA99BE6);
  static const blue = Color(0xFF2F7CF6);
  static const red = Color(0xFFE5484D);
  static const slate = Color(0xFF6B7A90);

  /// Text and pen colors offered first, in this order.
  static const inks = [abyss, white, teal, blue, coral, saffron, sage, lilac, red, slate];

  /// Raised surfaces in the dark theme (dock, sheets).
  static const night = Color(0xFF13213F);
  static const nightDock = Color(0xFF1B2B52);
}

abstract final class SdRadius {
  static const chip = 999.0;
  static const control = 14.0;
  static const card = 20.0;
  static const sheet = 28.0;
}

abstract final class SdMotion {
  static const tap = Duration(milliseconds: 120);
  static const quick = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 260);
  static const sheet = Duration(milliseconds: 380);
  static const page = Duration(milliseconds: 420);
  static const enter = Curves.easeOutExpo;
  static const exit = Curves.easeInExpo;
  static const move = Curves.easeInOutCubic;
}

/// [d], or zero when the system asks for reduced motion.
Duration sdDur(BuildContext context, Duration d) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;

ThemeData buildLightTheme() => _build(
  ColorScheme.fromSeed(
    seedColor: SdColors.teal,
    brightness: Brightness.light,
  ).copyWith(primary: SdColors.teal, surface: SdColors.foam, onSurface: SdColors.abyss),
);

ThemeData buildDarkTheme() => _build(
  ColorScheme.fromSeed(
    seedColor: SdColors.aqua,
    brightness: Brightness.dark,
  ).copyWith(primary: SdColors.aqua, onPrimary: SdColors.abyss, surface: SdColors.abyss),
);

ThemeData _build(ColorScheme scheme) {
  final light = scheme.brightness == Brightness.light;
  final base = ThemeData(colorScheme: scheme, fontFamily: 'Manrope', useMaterial3: true);
  TextStyle? outfit(TextStyle? s) => s?.copyWith(fontFamily: 'Outfit');
  final t = base.textTheme;
  const axis = SharedAxisPageTransitionsBuilder(transitionType: SharedAxisTransitionType.horizontal);
  final control = RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadius.control));
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    // Transparent app bars can't infer it: keep status-bar icons readable.
    appBarTheme: base.appBarTheme.copyWith(
      systemOverlayStyle: light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: axis,
        TargetPlatform.iOS: axis,
        TargetPlatform.windows: axis,
        TargetPlatform.macOS: axis,
        TargetPlatform.linux: axis,
      },
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: light ? SdColors.white : SdColors.night,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(SdRadius.sheet))),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SdRadius.card)),
    ),
    chipTheme: base.chipTheme.copyWith(shape: const StadiumBorder(), side: BorderSide.none),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: control)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: control)),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SdColors.abyss,
      contentTextStyle: const TextStyle(color: SdColors.white, fontFamily: 'Manrope', fontWeight: FontWeight.w600),
      shape: control,
    ),
    iconTheme: base.iconTheme.copyWith(size: 22),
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
