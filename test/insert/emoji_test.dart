import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_model.dart';

import '../helpers.dart';
import 'insert_test_helpers.dart';

void main() {
  testWidgets('choisir un émoji le pose sur la page, et la carte le montre', (t) async {
    final app = appWithPhoto(null);
    await openInsert(t, app, w: 420, h: 900);
    await tapKey(t, 'insert-sticker');
    await tapKey(t, 'stickerTab-emoji');
    await t.tap(find.text('😀').first);
    await t.pumpAndSettle();
    final e = inkOf(t).layer.items.single;
    expect(e.kind, PageItemKind.emoji);
    expect(e.ref, '😀');
    await t.tap(find.byIcon(LucideIcons.chevronLeft));
    await settleIo(t);
    expect(find.byKey(const Key('cardSticker')), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets('un autocollant 3D se pose comme les autres', (t) async {
    final app = appWithPhoto(null);
    await openInsert(t, app, w: 420, h: 900);
    await tapKey(t, 'insert-sticker');
    await tapKey(t, 'sticker-fluent/dove');
    final i = inkOf(t).layer.items.single;
    expect((i.kind, i.ref), (PageItemKind.sticker, 'fluent/dove'));
    expect(
      find.descendant(of: find.byKey(Key('item-${i.id}')), matching: find.byType(Image)),
      findsOneWidget,
    );
    await unmountApp(t);
  });
}
