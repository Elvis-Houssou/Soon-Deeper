import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/note/note_dock.dart';

import '../helpers.dart';
import '../insert/insert_test_helpers.dart';

/// Opens a note at [size] (logical pixels).
Future<void> openAt(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(locale: const Locale('fr'));
  final id = (await t.runAsync(() => seedNote(app, title: 'Paix', plainText: 'Corps')))!;
  await t.pumpWidget(app);
  await settleIo(t);
  await openNote(t, id);
}

void main() {
  testWidgets('tablette : barre des modes en haut et outils toujours visibles, sans dock ni tiroir', (t) async {
    await openAt(t, const Size(1280, 800));
    expect(find.byKey(const Key('modeBar')), findsOneWidget);
    expect(find.byType(NoteDock), findsNothing);
    expect(find.byKey(const Key('textPalette')), findsOneWidget);
    expect(find.byKey(const Key('sheetHandle')), findsNothing);
    await t.tap(find.byKey(const Key('mode-stylus')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('stylusPalette')), findsOneWidget);
    expect(find.byKey(const Key('textPalette')), findsNothing);
    // Tools sit above the page, not over it.
    final bar = t.getRect(find.byKey(const Key('modeBar')));
    final tools = t.getRect(find.byKey(const Key('stylusPalette')));
    expect(tools.top, greaterThanOrEqualTo(bar.bottom - 1));
    await unmountApp(t);
  });

  testWidgets('téléphone : le dock reste, pas de barre des modes', (t) async {
    await openAt(t, const Size(412, 900));
    expect(find.byType(NoteDock), findsOneWidget);
    expect(find.byKey(const Key('modeBar')), findsNothing);
    await unmountApp(t);
  });
}
