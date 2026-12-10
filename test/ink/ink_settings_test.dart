import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:soon_deeper/ink/ink_settings.dart';

const coral = Color(0xFFFF8A6B), blue = Color(0xFF2F7CF6), lilac = Color(0xFFA99BE6);

Future<ProviderContainer> fresh() async {
  final c = ProviderContainer();
  c.read(inkSettingsProvider);
  await c.read(inkSettingsProvider.notifier).ready;
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('chaque outil garde ses réglages', () async {
    final c = await fresh();
    final n = c.read(inkSettingsProvider.notifier);
    await n.selectTool(InkTool.fountain);
    await n.updateCurrent(color: coral, width: 6);
    await n.selectTool(InkTool.pen);
    await n.updateCurrent(color: blue);
    await n.selectTool(InkTool.fountain);
    expect(c.read(inkSettingsProvider).current.color, coral);
    expect(c.read(inkSettingsProvider).current.width, 6);
    final c2 = await fresh();
    expect(c2.read(inkSettingsProvider).tool, InkTool.fountain);
    expect(c2.read(inkSettingsProvider).current.color, coral);
    expect(c2.read(inkSettingsProvider).pens[InkTool.pen]!.color, blue);
  });

  test('favoris : épingler, appliquer, retirer, 8 au plus, pas de doublon', () async {
    final c = await fresh();
    final n = c.read(inkSettingsProvider.notifier);
    await n.selectTool(InkTool.brush);
    await n.updateCurrent(color: lilac);
    await n.pin();
    await n.pin();
    expect(c.read(inkSettingsProvider).favorites, hasLength(1));
    await n.selectTool(InkTool.pen);
    await n.applyFavorite(0);
    expect(c.read(inkSettingsProvider).tool, InkTool.brush);
    expect(c.read(inkSettingsProvider).current.color, lilac);
    for (var w = 1.0; w <= 10; w++) {
      await n.updateCurrent(width: w);
      await n.pin();
    }
    expect(c.read(inkSettingsProvider).favorites, hasLength(8));
    await n.unpin(0);
    expect(c.read(inkSettingsProvider).favorites, hasLength(7));
    final c2 = await fresh();
    expect(c2.read(inkSettingsProvider).favorites, hasLength(7));
  });
}
