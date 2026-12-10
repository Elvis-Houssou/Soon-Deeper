import 'package:material_ui/material_ui.dart';

/// Shape a custom style starts from (creator "point de départ").
enum VerseBase { highlight, card, bubble, frame, plain }

enum RefPosition { top, bottom, badge }

enum VerseEffect { italic, shadow, tilt, glow }

/// How a verse block looks. Built-in styles ([builtin] set) have a dedicated
/// rendering; custom styles ([builtin] null) are drawn from the parameters.
class VerseStyle {
  const VerseStyle({
    required this.id,
    required this.name,
    this.builtin,
    this.base = VerseBase.highlight,
    this.font = 'Manrope',
    this.size = 16,
    this.color = const Color(0xFFFF8A6B),
    this.refPosition = RefPosition.top,
    this.align = TextAlign.left,
    this.icon = '',
    this.effects = const {},
  });

  final String id;
  final String name;
  final String? builtin;
  final VerseBase base;
  final String font;
  final double size;
  final Color color;
  final RefPosition refPosition;
  final TextAlign align;
  final String icon;
  final Set<VerseEffect> effects;

  VerseStyle copyWith({
    String? id,
    String? name,
    String? Function()? builtin,
    VerseBase? base,
    String? font,
    double? size,
    Color? color,
    RefPosition? refPosition,
    TextAlign? align,
    String? icon,
    Set<VerseEffect>? effects,
  }) => VerseStyle(
    id: id ?? this.id,
    name: name ?? this.name,
    builtin: builtin != null ? builtin() : this.builtin,
    base: base ?? this.base,
    font: font ?? this.font,
    size: size ?? this.size,
    color: color ?? this.color,
    refPosition: refPosition ?? this.refPosition,
    align: align ?? this.align,
    icon: icon ?? this.icon,
    effects: effects ?? this.effects,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'builtin': builtin,
    'base': base.name,
    'font': font,
    'size': size,
    'color': color.toARGB32(),
    'ref': refPosition.name,
    'align': align.name,
    'icon': icon,
    'effects': [for (final e in effects) e.name],
  };

  factory VerseStyle.fromJson(Map<String, dynamic> j) => VerseStyle(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    builtin: j['builtin'] as String?,
    base: VerseBase.values.asNameMap()[j['base']] ?? VerseBase.highlight,
    font: j['font'] as String? ?? 'Manrope',
    size: (j['size'] as num? ?? 16).toDouble(),
    color: Color(j['color'] as int? ?? 0xFFFF8A6B),
    refPosition: RefPosition.values.asNameMap()[j['ref']] ?? RefPosition.top,
    align: TextAlign.values.asNameMap()[j['align']] ?? TextAlign.left,
    icon: j['icon'] as String? ?? '',
    effects: {for (final e in j['effects'] as List? ?? const []) ?VerseEffect.values.asNameMap()[e]},
  );
}

const defaultVerseStyleId = 'surligne';

/// The 12 built-in styles (mockup §4). Their parameters are the starting point
/// when the creator opens from a built-in.
const builtinVerseStyles = <VerseStyle>[
  VerseStyle(id: 'surligne', builtin: 'surligne', name: 'Surligné', size: 15.5),
  VerseStyle(id: 'halo', builtin: 'halo', name: 'Halo', base: VerseBase.card, size: 14.5),
  VerseStyle(
    id: 'carte',
    builtin: 'carte',
    name: 'Carte dégradée',
    base: VerseBase.card,
    font: 'Outfit',
    color: Color(0xFF2F7CF6),
    refPosition: RefPosition.bottom,
  ),
  VerseStyle(
    id: 'parchemin',
    builtin: 'parchemin',
    name: 'Parchemin',
    base: VerseBase.frame,
    font: 'Cormorant Garamond',
    size: 18,
    color: Color(0xFFB83A2E),
    refPosition: RefPosition.bottom,
  ),
  VerseStyle(
    id: 'citation',
    builtin: 'citation',
    name: 'Grande citation',
    base: VerseBase.plain,
    font: 'Playfair Display',
    size: 19,
    color: Color(0xFF0E7C70),
    refPosition: RefPosition.bottom,
    align: TextAlign.center,
    effects: {VerseEffect.italic},
  ),
  VerseStyle(
    id: 'postit',
    builtin: 'postit',
    name: 'Post-it',
    base: VerseBase.plain,
    font: 'Kalam',
    size: 15,
    color: Color(0xFFF6B93B),
    effects: {VerseEffect.tilt, VerseEffect.shadow},
  ),
  VerseStyle(
    id: 'ruban',
    builtin: 'ruban',
    name: 'Ruban',
    base: VerseBase.plain,
    size: 15,
    color: Color(0xFF6B5BC4),
    refPosition: RefPosition.badge,
    icon: '📖',
  ),
  VerseStyle(
    id: 'bulle',
    builtin: 'bulle',
    name: 'Bulle',
    base: VerseBase.bubble,
    size: 14.5,
    color: Color(0xFF0E7C70),
    refPosition: RefPosition.bottom,
    icon: '🕊',
  ),
  VerseStyle(
    id: 'neon',
    builtin: 'neon',
    name: 'Néon',
    base: VerseBase.plain,
    font: 'Outfit',
    size: 20,
    color: Color(0xFF5EE6D0),
    refPosition: RefPosition.bottom,
    align: TextAlign.center,
    effects: {VerseEffect.glow},
  ),
  VerseStyle(
    id: 'cadre',
    builtin: 'cadre',
    name: 'Double cadre doré',
    base: VerseBase.frame,
    font: 'Cormorant Garamond',
    size: 18,
    color: Color(0xFFF6B93B),
    refPosition: RefPosition.bottom,
    align: TextAlign.center,
  ),
  VerseStyle(
    id: 'machine',
    builtin: 'machine',
    name: 'Machine à écrire',
    base: VerseBase.plain,
    font: 'Space Mono',
    size: 13,
    color: Color(0xFF2B2622),
    refPosition: RefPosition.badge,
  ),
  VerseStyle(
    id: 'affiche',
    builtin: 'affiche',
    name: 'Affiche',
    base: VerseBase.plain,
    font: 'Abril Fatface',
    size: 30,
    color: Color(0xFFC2502F),
    refPosition: RefPosition.bottom,
    align: TextAlign.center,
  ),
];

/// Style to draw for a verse whose `styleId` is [id] (null = "the default").
/// A missing style (e.g. a deleted custom one) falls back to [defaultId], then
/// to Surligné — a verse is never drawn without a style.
VerseStyle resolveVerseStyle(String? id, List<VerseStyle> custom, String defaultId) {
  VerseStyle? find(String? i) => i == null
      ? null
      : builtinVerseStyles.where((s) => s.id == i).firstOrNull ?? custom.where((s) => s.id == i).firstOrNull;
  return find(id) ?? find(defaultId) ?? builtinVerseStyles.first;
}
