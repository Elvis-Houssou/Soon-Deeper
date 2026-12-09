import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('passer en anglais change l’interface', (t) async {
    await t.pumpWidget(testApp(locale: const Locale('fr')));
    await t.pumpAndSettle();
    await goTo(t, '/settings');
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('suppression définitive demande confirmation', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final id = await seedNote(app, title: 'À jeter', plainText: '');
    await trashIn(app, id);
    await t.pumpWidget(app);
    await goTo(t, '/trash');
    await t.tap(find.byTooltip('Supprimer définitivement'));
    await t.pumpAndSettle();
    expect(find.textContaining('irréversible'), findsOneWidget);
  });

  testWidgets('restaurer une note depuis la corbeille', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final id = await seedNote(app, title: 'Gardée', plainText: '');
    await trashIn(app, id);
    await t.pumpWidget(app);
    await goTo(t, '/trash');
    await t.tap(find.byTooltip('Restaurer'));
    await t.pumpAndSettle();
    expect((await containerOf(app).read(noteRepositoryProvider).getNote(id))!, isNotNull);
    expect(find.text('Gardée'), findsNothing);
  });
}
