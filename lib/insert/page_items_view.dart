import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../data/image_store.dart';
import '../ink/ink_controller.dart';
import '../ink/ink_model.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_style.dart';
import '../verses/verse_view.dart';
import 'free_verse.dart';
import 'image_filters.dart';

/// Photos and stickers of the free layer, under the ink and over the text.
/// Anchored to the page: they follow the note's scroll and the ink scale.
/// In insert mode ([active]) a tap selects an item; a drag moves it; its
/// handles resize it (ratio kept) and rotate it. Each gesture is one undo step.
class PageItemsView extends StatefulWidget {
  const PageItemsView({
    super.key,
    required this.controller,
    required this.scroll,
    required this.width,
    required this.active,
    required this.store,
    this.onPickVerse,
    this.onEditVerse,
    this.behind,
  });

  /// Only the items behind the text (true), only those in front (false), or all (null).
  final bool? behind;

  /// Long press on a free verse outside insert mode: the note picks it up.
  final void Function(String id)? onPickVerse;

  /// Double tap on a free verse in insert mode.
  final void Function(PageItem item)? onEditVerse;

  final InkController controller;
  final ScrollController scroll;

  /// Width of the note body, for the ink scale.
  final double width;
  final bool active;
  final ImageStore store;

  @override
  State<PageItemsView> createState() => _PageItemsViewState();
}

class _PageItemsViewState extends State<PageItemsView> {
  static const _handle = 28.0, _rotateGap = 32.0, _minSize = 24.0;

  InkController get _c => widget.controller;

  // Gesture start state.
  PageItem? _start;
  Offset _down = Offset.zero;

  double get _scale => inkScale(_c.layer, widget.width);
  double get _dy => widget.scroll.hasClients ? widget.scroll.offset : 0.0;

  Rect _view(PageItem i) {
    final s = _scale;
    return Rect.fromLTWH(i.rect.left * s, i.rect.top * s - _dy, i.rect.width * s, i.rect.height * s);
  }

  static Offset _rotate(Offset v, double a) =>
      Offset(v.dx * math.cos(a) - v.dy * math.sin(a), v.dx * math.sin(a) + v.dy * math.cos(a));

  void _begin(PageItem i, Offset global) {
    _c.selectItem(i.id);
    _start = i;
    _down = global;
    _c.beginTransform();
  }

  void _scrollBy(double dy) {
    final s = widget.scroll;
    if (!s.hasClients) return;
    s.jumpTo((s.offset - dy).clamp(0.0, s.position.maxScrollExtent));
  }

  void _end() {
    if (_start == null) return;
    _start = null;
    _c.endTransform();
  }

  void _move(Offset global) {
    final st = _start!;
    _c.updateItem(st.copyWith(rect: st.rect.shift((global - _down) / _scale)));
  }

  void _resize(Offset global) {
    final st = _start!;
    // Drag in the item's own (unrotated) axes; the larger axis drives the size.
    final d = _rotate(global - _down, -st.rotation) / _scale;
    final ratio = st.rect.height / st.rect.width;
    final grow = d.dx.abs() >= (d.dy / ratio).abs() ? d.dx : d.dy / ratio;
    final w = math.max(_minSize / _scale, st.rect.width + grow);
    _c.updateItem(st.copyWith(rect: Rect.fromLTWH(st.rect.left, st.rect.top, w, w * ratio)));
  }

  void _turn(Offset global, Offset center) {
    final st = _start!;
    final a = (global - center).direction - (_down - center).direction;
    _c.updateItem(st.copyWith(rotation: st.rotation + a));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_c, widget.scroll]),
    builder: (context, _) {
      final accent = Theme.of(context).colorScheme.primary;
      final sel = widget.active ? _c.layer.items.where((i) => i.id == _c.selectedItemId).firstOrNull : null;
      RenderBox? box() => context.findRenderObject() as RenderBox?;
      return ClipRect(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (widget.active)
              Positioned.fill(
                // The items layer covers the editor: it scrolls the note itself.
                child: Listener(
                  onPointerSignal: (s) {
                    if (s is PointerScrollEvent) _scrollBy(-s.scrollDelta.dy);
                  },
                  onPointerPanZoomUpdate: (e) => _scrollBy(e.panDelta.dy),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _c.selectItem(null),
                    onVerticalDragUpdate: (d) => _scrollBy(d.delta.dy),
                  ),
                ),
              ),
            for (final i in _c.layer.items.where((i) => widget.behind == null || i.behind == widget.behind))
              Positioned.fromRect(
                key: Key('item-${i.id}'),
                rect: _view(i),
                // Outside insert mode only a free verse answers, to a long press.
                child: IgnorePointer(
                  ignoring: !widget.active && (i.kind != PageItemKind.verse || widget.onPickVerse == null),
                  child: GestureDetector(
                    dragStartBehavior: DragStartBehavior.down,
                    onLongPress: widget.active ? null : () => widget.onPickVerse?.call(i.id),
                    onTap: widget.active ? () => _c.selectItem(i.id) : null,
                    onDoubleTap: widget.active && i.kind == PageItemKind.verse && widget.onEditVerse != null
                        ? () => widget.onEditVerse!(i)
                        : null,
                    onPanStart: widget.active ? (d) => _begin(i, d.globalPosition) : null,
                    onPanUpdate: widget.active ? (d) => _move(d.globalPosition) : null,
                    onPanEnd: widget.active ? (_) => _end() : null,
                    onPanCancel: widget.active ? _end : null,
                    child: Transform.rotate(
                      angle: i.rotation,
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(border: sel?.id == i.id ? Border.all(color: accent, width: 2) : null),
                        child: PageItemContent(item: i, store: widget.store),
                      ),
                    ),
                  ),
                ),
              ),
            if (sel != null)
              ...() {
                final r = _view(sel);
                final c = r.center;
                final corner = c + _rotate(Offset(r.width / 2, r.height / 2), sel.rotation);
                final top = c + _rotate(Offset(0, -r.height / 2 - _rotateGap), sel.rotation);
                Widget handle(String key, Offset at, IconData icon, GestureDragUpdateCallback onUpdate) => Positioned(
                  left: at.dx - _handle / 2,
                  top: at.dy - _handle / 2,
                  width: _handle,
                  height: _handle,
                  child: GestureDetector(
                    key: Key(key),
                    dragStartBehavior: DragStartBehavior.down,
                    onPanStart: (d) => _begin(sel, d.globalPosition),
                    onPanUpdate: onUpdate,
                    onPanEnd: (_) => _end(),
                    onPanCancel: _end,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                      child: Icon(icon, size: 16, color: Colors.white),
                    ),
                  ),
                );
                return [
                  handle('itemResize', corner, LucideIcons.maximize2, (d) => _resize(d.globalPosition)),
                  handle('itemRotate', top, LucideIcons.rotateCw, (d) {
                    final center = box()?.localToGlobal(_view(_start ?? sel).center) ?? Offset.zero;
                    _turn(d.globalPosition, center);
                  }),
                ];
              }(),
          ],
        ),
      );
    },
  );
}

/// One item at its displayed size: a cropped, filtered image or a sticker.
class PageItemContent extends ConsumerWidget {
  const PageItemContent({super.key, required this.item, required this.store});

  final PageItem item;
  final ImageStore store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.kind == PageItemKind.verse) {
      final style = resolveVerseStyle(
        item.styleId,
        ref.watch(customVerseStylesProvider).value ?? const [],
        ref.watch(settingsProvider.select((s) => s.defaultVerseStyleId)),
      );
      // Laid out at its original width, then scaled into the item's frame.
      return FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: item.baseWidth ?? item.rect.width,
          child: VerseView(
            style: style,
            refLabel: verseItemLabel(item, Localizations.localeOf(context).languageCode),
            text: item.text ?? '',
          ),
        ),
      );
    }
    if (item.kind == PageItemKind.emoji) return FittedBox(child: Text(item.ref, style: const TextStyle(fontSize: 96)));
    if (item.kind == PageItemKind.sticker) {
      return SvgPicture.asset('assets/stickers/${item.ref}.svg', fit: BoxFit.contain);
    }
    final file = store.fileFor(item.ref);
    if (!file.existsSync()) return _Missing(id: item.id);
    return LayoutBuilder(
      builder: (context, box) {
        final c = item.crop;
        // Whole image at the size that shows the cropped part at [box].
        final w = box.maxWidth / c.width, h = box.maxHeight / c.height;
        final dpr = MediaQuery.devicePixelRatioOf(context);
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: w,
            maxWidth: w,
            minHeight: h,
            maxHeight: h,
            child: Transform.translate(
              offset: Offset(-c.left * w, -c.top * h),
              child: ColorFiltered(
                colorFilter: imageFilterMatrix(item.filter),
                child: Image.file(
                  file,
                  width: w,
                  height: h,
                  fit: BoxFit.fill,
                  // Decoded at display size, never at full resolution.
                  // Decode steps of 256 px: a resize does not re-decode every frame.
                  cacheWidth: ((w * dpr) / 256).ceil() * 256,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => _Missing(id: item.id),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: Key('missing-$id'),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(2),
      // Shrinks to fit a tiny item instead of overflowing.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.imageOff, color: scheme.onSurfaceVariant),
            Text(AppLocalizations.of(context).imageMissing, style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
