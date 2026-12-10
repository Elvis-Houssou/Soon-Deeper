import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/app/theme.dart';

void main() {
  test('icônes de la barre d’état lisibles : sombres en clair, claires en sombre', () {
    expect(buildLightTheme().appBarTheme.systemOverlayStyle, SystemUiOverlayStyle.dark);
    expect(buildDarkTheme().appBarTheme.systemOverlayStyle, SystemUiOverlayStyle.light);
  });
}
