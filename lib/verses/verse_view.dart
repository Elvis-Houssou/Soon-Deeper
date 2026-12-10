import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import 'verse_style.dart';

/// A verse drawn in [style]. Without [editableText] it is the display
/// rendering (full decoration, built from [text]); with it, the same frame and
/// reference around the editable text.
class VerseView extends StatelessWidget {
  const VerseView({super.key, required this.style, required this.refLabel, required this.text, this.editableText});

  final VerseStyle style;
  final String refLabel;
  final String text;
  final Widget? editableText;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final r = _Render(style, refLabel, text, editableText, b, Theme.of(context).colorScheme.onSurface);
    return switch (style.builtin) {
      'surligne' => r.surligne(),
      'halo' => r.halo(),
      'carte' => r.carte(),
      'parchemin' => r.parchemin(),
      'citation' => r.citation(),
      'postit' => r.postit(),
      'ruban' => r.ruban(),
      'bulle' => r.bulle(),
      'neon' => r.neon(),
      'cadre' => r.cadre(),
      'machine' => r.machine(),
      'affiche' => r.affiche(),
      _ => r.custom(),
    };
  }
}

Color _ink(Brightness b) => b == Brightness.light ? SdColors.abyss : const Color(0xFFE6ECF5);

/// Main text style of [style], also used by the editable text of a verse block.
TextStyle verseTextStyle(VerseStyle style, Brightness b) {
  final ink = _ink(b);
  final base = TextStyle(fontFamily: style.font, fontSize: style.size, height: 1.5, color: ink);
  return switch (style.builtin) {
    'surligne' => base.copyWith(backgroundColor: SdColors.coral.withValues(alpha: 0.38)),
    'halo' => base.copyWith(color: const Color(0xFFFFD3C6)),
    'carte' => base.copyWith(color: Colors.white, height: 1.45),
    'parchemin' => base.copyWith(color: const Color(0xFF3B2F1E), height: 1.4),
    'citation' => base.copyWith(fontStyle: FontStyle.italic, height: 1.35),
    'postit' => base.copyWith(color: const Color(0xFF3A3220), height: 1.35),
    'ruban' => base.copyWith(color: b == Brightness.light ? const Color(0xFF2A2550) : ink),
    'bulle' => base.copyWith(color: const Color(0xFF0B3D37)),
    'neon' => base.copyWith(
      color: SdColors.aqua,
      fontWeight: FontWeight.w600,
      shadows: const [
        Shadow(color: Color(0xCC5EE6D0), blurRadius: 8),
        Shadow(color: Color(0x805EE6D0), blurRadius: 22),
      ],
    ),
    'cadre' => base.copyWith(height: 1.35),
    'machine' => base.copyWith(color: const Color(0xFF2B2622), height: 1.6),
    'affiche' => base.copyWith(color: SdColors.abyss, height: 1),
    _ => base.copyWith(
      color: style.base == VerseBase.card ? Colors.white : null,
      backgroundColor: style.base == VerseBase.highlight ? style.color.withValues(alpha: 0.45) : null,
      fontStyle: style.effects.contains(VerseEffect.italic) ? FontStyle.italic : null,
      shadows: style.effects.contains(VerseEffect.glow)
          ? [Shadow(color: style.color.withValues(alpha: 0.7), blurRadius: 10)]
          : null,
    ),
  };
}

const _verseText = Key('verseText');
const _verseSurface = Key('verseSurface');

class _Render {
  _Render(this.s, this.ref, this.text, this.editable, this.b, this.onSurface);

  final VerseStyle s;
  final String ref;
  final String text;
  final Widget? editable;
  final Brightness b;
  final Color onSurface;

  bool get light => b == Brightness.light;
  TextStyle get main => verseTextStyle(s, b);

  /// Uppercase, bold, spaced reference label.
  Widget refText(Color color, {String prefix = '', String suffix = '', bool caps = true, TextAlign? align}) => Text(
    '$prefix${caps ? ref.toUpperCase() : ref}$suffix',
    textAlign: align,
    style: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      letterSpacing: caps ? 0.9 : 0,
      color: color,
    ),
  );

  /// The verse text: the editable widget in edit mode, else [display] (or plain text).
  Widget body({Widget? display, TextAlign? align}) =>
      editable ?? display ?? Text(text, key: _verseText, style: main, textAlign: align);

  Widget surface({
    required Widget child,
    Color? color,
    Gradient? gradient,
    BoxBorder? border,
    BorderRadius? radius,
    List<BoxShadow>? shadow,
    EdgeInsets padding = const EdgeInsets.all(14),
  }) => DecoratedBox(
    key: _verseSurface,
    decoration: BoxDecoration(
      color: color,
      gradient: gradient,
      border: border,
      borderRadius: radius,
      boxShadow: shadow,
    ),
    child: Padding(padding: padding, child: child),
  );

  Widget column(List<Widget> children, {CrossAxisAlignment cross = CrossAxisAlignment.start}) =>
      Column(crossAxisAlignment: cross, mainAxisSize: MainAxisSize.min, children: children);

  Widget surligne() => column([
    refText(light ? const Color(0xFFC2502F) : SdColors.coral),
    const SizedBox(height: 2),
    body(),
  ]);

  Widget halo() => surface(
    color: const Color(0xFF0E1A36),
    radius: BorderRadius.circular(14),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: SdColors.coral.withValues(alpha: 0.12),
        border: Border.all(color: SdColors.coral.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: column([refText(SdColors.coral), const SizedBox(height: 4), body()]),
      ),
    ),
  );

  Widget carte() => surface(
    gradient: const LinearGradient(colors: [Color(0xFF0F3B4C), Color(0xFF2F7CF6)]),
    radius: BorderRadius.circular(14),
    shadow: const [BoxShadow(color: Color(0x4D2F7CF6), blurRadius: 20, offset: Offset(0, 8))],
    padding: const EdgeInsets.all(16),
    child: column([
      body(
        display: Text('« $text »', key: _verseText, style: main),
      ),
      const SizedBox(height: 8),
      refText(SdColors.aqua),
    ]),
  );

  Widget parchemin() {
    final first = text.isEmpty ? '' : String.fromCharCode(text.runes.first);
    final rest = text.isEmpty ? '' : text.substring(first.length);
    return surface(
      color: const Color(0xFFF5EEDF),
      border: Border.all(color: const Color(0xFFE3D6B8)),
      radius: BorderRadius.circular(4),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: column([
        body(
          display: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                first,
                style: const TextStyle(
                  fontFamily: 'Playfair Display',
                  fontSize: 34,
                  height: 1,
                  color: Color(0xFFB83A2E),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(rest, key: _verseText, style: main),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            ref,
            style: const TextStyle(
              fontFamily: 'Cormorant Garamond',
              fontStyle: FontStyle.italic,
              fontSize: 15,
              color: Color(0xFFB83A2E),
            ),
          ),
        ),
      ]),
    );
  }

  Widget citation() => column(cross: CrossAxisAlignment.center, [
    const Text(
      '“',
      style: TextStyle(fontFamily: 'Playfair Display', fontSize: 46, height: 0.9, color: SdColors.aqua),
    ),
    body(align: TextAlign.center),
    const SizedBox(height: 8),
    refText(light ? SdColors.teal : SdColors.aqua, prefix: '— '),
  ]);

  Widget postit() => Center(
    child: Transform.rotate(
      angle: -2.5 * math.pi / 180,
      child: SizedBox(
        width: 260,
        child: surface(
          color: const Color(0xFFFFF1B8),
          shadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 8))],
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          child: column([
            Text(
              ref,
              style: const TextStyle(
                fontFamily: 'Kalam',
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: Color(0xFF3A3220),
              ),
            ),
            body(),
          ]),
        ),
      ),
    ),
  );

  Widget ruban() => column([
    DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFF6B5BC4),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: refText(Colors.white, prefix: '📖 '),
      ),
    ),
    const SizedBox(height: 10),
    body(),
  ]);

  Widget bulle() => column([
    surface(
      color: const Color(0xFFE6F5F2),
      radius: const BorderRadius.only(
        topLeft: Radius.circular(18),
        topRight: Radius.circular(18),
        bottomRight: Radius.circular(18),
        bottomLeft: Radius.circular(4),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: body(),
    ),
    const SizedBox(height: 6),
    refText(light ? SdColors.teal : SdColors.aqua, prefix: '🕊 ', caps: false),
  ]);

  Widget neon() {
    final words = text.split(' ');
    final head = words.take(4).join(' ').toUpperCase();
    final tail = words.skip(4).join(' ');
    return surface(
      color: const Color(0xFF070D1F),
      radius: BorderRadius.circular(12),
      padding: const EdgeInsets.all(18),
      child: column(cross: CrossAxisAlignment.center, [
        body(
          display: Text(head, key: _verseText, style: main, textAlign: TextAlign.center),
          align: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          editable == null && tail.isNotEmpty ? '$tail · $ref' : ref,
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: 'Manrope', fontSize: 13, color: Color(0xFFC9F7EF)),
        ),
      ]),
    );
  }

  Widget cadre() {
    final gold = light ? const Color(0xFF7D5306) : SdColors.saffron;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: SdColors.saffron),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: SdColors.saffron, width: 2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: column(cross: CrossAxisAlignment.center, [
              body(align: TextAlign.center),
              const SizedBox(height: 6),
              refText(gold, prefix: '✦ ', suffix: ' ✦'),
            ]),
          ),
        ),
      ),
    );
  }

  Widget machine() => surface(
    color: const Color(0xFFF7F5F0),
    radius: BorderRadius.circular(4),
    child: column([
      DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFF2B2622)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          child: Text(
            ref.toUpperCase(),
            style: const TextStyle(fontFamily: 'Space Mono', fontSize: 13, color: Color(0xFFF7F5F0)),
          ),
        ),
      ),
      body(
        display: Text('${text}_', key: _verseText, style: main),
      ),
    ]),
  );

  Widget affiche() {
    final i = text.indexOf(' ');
    final word = i < 0 ? text : text.substring(0, i);
    final rest = i < 0 ? '' : text.substring(i + 1);
    return surface(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE3D3), Color(0xFFFDF2E9), Color(0xFFE6F5F2)],
      ),
      radius: BorderRadius.circular(12),
      padding: const EdgeInsets.all(18),
      child: column(cross: CrossAxisAlignment.center, [
        body(
          align: TextAlign.center,
          display: column(cross: CrossAxisAlignment.center, [
            Text(word, key: _verseText, style: main, textAlign: TextAlign.center),
            if (rest.isNotEmpty)
              Text(
                rest,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Caveat', fontSize: 21, color: Color(0xFFC2502F)),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        refText(SdColors.teal),
      ]),
    );
  }

  /// Custom styles: the creator's rendering (mockup §5).
  Widget custom() {
    final c = s.color;
    final center = s.align == TextAlign.center;
    final refColor = s.base == VerseBase.card ? Colors.white : c;
    final icon = s.icon.isEmpty ? '' : '${s.icon} ';
    final refWidget = s.refPosition == RefPosition.badge
        ? DecoratedBox(
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: refText(Colors.white, prefix: icon),
            ),
          )
        : refText(refColor, prefix: icon);
    final textWidget = body(
      align: s.align,
      display: Text(
        text,
        key: _verseText,
        textAlign: s.align,
        style: main,
      ),
    );
    final content = column(cross: center ? CrossAxisAlignment.center : CrossAxisAlignment.start, [
      if (s.refPosition != RefPosition.bottom) ...[refWidget, const SizedBox(height: 6)],
      textWidget,
      if (s.refPosition == RefPosition.bottom) ...[const SizedBox(height: 8), refWidget],
    ]);
    final shadow = s.effects.contains(VerseEffect.shadow)
        ? const [BoxShadow(color: Color(0x2E0B1530), blurRadius: 26, offset: Offset(0, 12))]
        : null;
    Widget box = switch (s.base) {
      VerseBase.highlight => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: content),
      VerseBase.card => surface(
        gradient: LinearGradient(colors: [c, c.withValues(alpha: 0.7)]),
        radius: BorderRadius.circular(14),
        shadow: shadow,
        child: content,
      ),
      VerseBase.bubble => surface(
        color: Color.alphaBlend(c.withValues(alpha: 0.15), light ? SdColors.foam : SdColors.abyss),
        radius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
          bottomLeft: Radius.circular(4),
        ),
        shadow: shadow,
        child: content,
      ),
      VerseBase.frame => DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: c),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: c, width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Padding(padding: const EdgeInsets.all(14), child: content),
          ),
        ),
      ),
      VerseBase.plain => Padding(padding: const EdgeInsets.all(14), child: content),
    };
    if (shadow != null && (s.base == VerseBase.highlight || s.base == VerseBase.plain || s.base == VerseBase.frame)) {
      box = DecoratedBox(
        decoration: BoxDecoration(boxShadow: shadow, color: light ? Colors.white : SdColors.deep),
        child: box,
      );
    }
    if (s.effects.contains(VerseEffect.tilt)) box = Transform.rotate(angle: -2 * math.pi / 180, child: box);
    return box;
  }
}
