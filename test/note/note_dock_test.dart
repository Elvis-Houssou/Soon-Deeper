import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_canvas.dart';

import '../helpers.dart';

Future<void> openNew(WidgetTester t) async {
  t.view.physicalSize = const Size(420, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(testApp(locale: const Locale('fr')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
}

Future<void> tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

void main() {
  reviewFixes();
  testWidgets('la barre d’outils flotte en bas avec quatre outils', (t) async {
    await openNew(t);
    for (final m in ['text', 'stylus', 'insert', 'page']) {
      expect(find.byKey(Key('mode-$m')), findsOneWidget);
    }
    expect(t.getTopLeft(find.byKey(const Key('mode-text'))).dy, greaterThan(450));
  });

  testWidgets('toucher Stylet ouvre le panneau du stylet', (t) async {
    await openNew(t);
    await tapKey(t, 'mode-stylus');
    expect(find.byKey(const Key('stylusPalette')), findsOneWidget);
  });

  testWidgets('toucher à nouveau ferme le panneau mais garde le stylet', (t) async {
    await openNew(t);
    await tapKey(t, 'mode-stylus');
    await tapKey(t, 'mode-stylus');
    expect(find.byKey(const Key('stylusPalette')), findsNothing);
    final c = t.getRect(find.byType(InkCanvas)).center;
    t.binding.handlePointerEvent(PointerDownEvent(position: c, pointer: 7));
    for (var i = 1; i <= 10; i++) {
      t.binding.handlePointerEvent(
        PointerMoveEvent(position: c + Offset(i * 10, i * 3), delta: const Offset(10, 3), pointer: 7),
      );
    }
    t.binding.handlePointerEvent(PointerUpEvent(position: c + const Offset(100, 30), pointer: 7));
    await t.pumpAndSettle();
    expect(t.widget<InkCanvas>(find.byType(InkCanvas)).controller.layer.strokes, hasLength(1));
  });

  testWidgets('tirer le panneau vers le bas le ferme', (t) async {
    await openNew(t);
    await tapKey(t, 'mode-stylus');
    await t.drag(find.byKey(const Key('sheetHandle')), const Offset(0, 200));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('stylusPalette')), findsNothing);
  });

  testWidgets('le blanc est proposé pour le texte', (t) async {
    await openNew(t);
    await tapKey(t, 'mode-text');
    await t.ensureVisible(find.byKey(const Key('textColor')));
    await tapKey(t, 'textColor');
    expect(find.byKey(const Key('color-FFFFFF')), findsOneWidget);
  });
}

void reviewFixes() {
  testWidgets('un clavier ouvert par une fenêtre ne ferme pas le panneau Insérer', (t) async {
    await openNew(t);
    await tapKey(t, 'mode-insert');
    await tapKey(t, 'insert-link');
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pumpAndSettle();
    t.view.viewInsets = FakeViewPadding.zero;
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5)); // dismiss the picker
    await t.pumpAndSettle();
    expect(find.byKey(const Key('insertPalette')), findsOneWidget);
  });

  testWidgets('panneau ouvert : la page s’arrête au-dessus, le curseur reste visible', (t) async {
    await openNew(t);
    await tapKey(t, 'mode-text');
    final page = t.getRect(find.byKey(const Key('noteBody')));
    expect(page.bottom, lessThanOrEqualTo(t.getTopLeft(find.byKey(const Key('sheetHandle'))).dy + 1));
  });
}
