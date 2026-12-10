import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/image_store.dart';
import '../ink/ink_controller.dart';
import '../ink/ink_model.dart';
import '../l10n/app_localizations.dart';
import 'image_filters.dart';

/// Photos and stickers of the free layer, under the ink and over the text.
/// Anchored to the page: they follow the note's scroll and the ink scale.
class PageItemsView extends StatelessWidget {
  const PageItemsView({
    super.key,
    required this.controller,
    required this.scroll,
    required this.width,
    required this.active,
    required this.store,
  });

  final InkController controller;
  final ScrollController scroll;

  /// Width of the note body, for the ink scale.
  final double width;

  /// Insert mode: items can be selected and edited.
  final bool active;
  final ImageStore store;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !active,
    child: ListenableBuilder(
      listenable: Listenable.merge([controller, scroll]),
      builder: (context, _) {
        final layer = controller.layer;
        final s = inkScale(layer, width);
        final dy = scroll.hasClients ? scroll.offset : 0.0;
        return ClipRect(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final i in layer.items)
                Positioned(
                  key: Key('item-${i.id}'),
                  left: i.rect.left * s,
                  top: i.rect.top * s - dy,
                  width: i.rect.width * s,
                  height: i.rect.height * s,
                  child: Transform.rotate(
                    angle: i.rotation,
                    child: PageItemContent(item: i, store: store),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// One item at its displayed size: a cropped, filtered image or a sticker.
class PageItemContent extends StatelessWidget {
  const PageItemContent({super.key, required this.item, required this.store});

  final PageItem item;
  final ImageStore store;

  @override
  Widget build(BuildContext context) {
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
                  cacheWidth: (w * dpr).ceil(),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, color: scheme.onSurfaceVariant),
          Text(AppLocalizations.of(context).imageMissing, style: TextStyle(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}
