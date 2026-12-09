import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('l’app démarre en français avec le titre de la bibliothèque', (t) async {
    await t.pumpWidget(testApp(locale: const Locale('fr')));
    await t.pumpAndSettle();
    expect(find.text('Mes notes'), findsOneWidget);
  });

  testWidgets('l’app démarre en anglais', (t) async {
    await t.pumpWidget(testApp(locale: const Locale('en')));
    await t.pumpAndSettle();
    expect(find.text('My notes'), findsOneWidget);
  });
}
