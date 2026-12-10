import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/verses/verse_style.dart';

void main() {
  test('12 styles intégrés, identifiants uniques et attendus', () {
    expect(builtinVerseStyles.map((s) => s.id), [
      'surligne',
      'halo',
      'carte',
      'parchemin',
      'citation',
      'postit',
      'ruban',
      'bulle',
      'neon',
      'cadre',
      'machine',
      'affiche',
    ]);
    expect(builtinVerseStyles.every((s) => s.builtin == s.id), isTrue);
  });

  test('aller-retour JSON d’un style personnel', () {
    final s = builtinVerseStyles.first.copyWith(
      id: 'x',
      name: 'Mon style',
      builtin: () => null,
      base: VerseBase.bubble,
      effects: {VerseEffect.tilt, VerseEffect.glow},
      color: const Color(0xFFA99BE6),
      refPosition: RefPosition.badge,
      align: TextAlign.center,
      icon: '🕊',
      font: 'Kalam',
      size: 22,
    );
    final back = VerseStyle.fromJson(s.toJson());
    expect(back.id, 'x');
    expect(back.name, 'Mon style');
    expect(back.base, VerseBase.bubble);
    expect(back.effects, {VerseEffect.tilt, VerseEffect.glow});
    expect(back.color, const Color(0xFFA99BE6));
    expect(back.refPosition, RefPosition.badge);
    expect(back.align, TextAlign.center);
    expect(back.icon, '🕊');
    expect(back.font, 'Kalam');
    expect(back.size, 22);
    expect(back.builtin, isNull);
  });

  test('style introuvable : repli sur le défaut puis sur surligne', () {
    expect(resolveVerseStyle('disparu', const [], 'neon').id, 'neon');
    expect(resolveVerseStyle('disparu', const [], 'disparu-aussi').id, 'surligne');
    expect(resolveVerseStyle(null, const [], 'cadre').id, 'cadre');
    final mine = builtinVerseStyles.first.copyWith(id: 'm', builtin: () => null);
    expect(resolveVerseStyle('m', [mine], 'neon').id, 'm');
  });
}
