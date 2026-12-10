import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../data/image_store.dart';
import '../l10n/app_localizations.dart';
import 'note_document.dart';
import 'verse_block.dart';

/// Image blocks ([imageAttribution]): the picture full width with a caption under it,
/// or at 40 % on the left / right with the block's text beside it. A tap on the picture calls [onMenu].
class ImageBlockComponentBuilder implements ComponentBuilder {
  const ImageBlockComponentBuilder({required this.store, this.onMenu});

  final ImageStore store;
  final void Function(String nodeId)? onMenu;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode || node.getMetadataValue('blockType') != imageAttribution) return null;
    return ImageBlockViewModel(
      nodeId: node.id,
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      selectionColor: const Color(0x00000000),
      image: node.getMetadataValue('img') as String? ?? '',
      layout: node.getMetadataValue('imgLayout') as String? ?? 'inline',
      ratio: (node.getMetadataValue('imgRatio') as num?)?.toDouble() ?? .75,
    );
  }

  @override
  Widget? createComponent(SingleColumnDocumentComponentContext context, SingleColumnLayoutComponentViewModel vm) =>
      vm is ImageBlockViewModel
      ? ImageBlockComponent(key: context.componentKey, viewModel: vm, store: store, onMenu: onMenu)
      : null;
}

class ImageBlockViewModel extends ParagraphComponentViewModel {
  ImageBlockViewModel({
    required super.nodeId,
    required super.text,
    required super.textStyleBuilder,
    required super.selectionColor,
    super.opacity,
    required this.image,
    required this.layout,
    required this.ratio,
  }) : super(blockType: imageAttribution);

  String image, layout;
  double ratio;

  @override
  ImageBlockViewModel copy() => internalCopy(
    ImageBlockViewModel(
      nodeId: nodeId,
      text: text.copy(),
      textStyleBuilder: textStyleBuilder,
      selectionColor: selectionColor,
      opacity: opacity,
      image: image,
      layout: layout,
      ratio: ratio,
    ),
  ) as ImageBlockViewModel;

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is ImageBlockViewModel &&
      image == other.image &&
      layout == other.layout &&
      ratio == other.ratio;

  @override
  int get hashCode => Object.hash(super.hashCode, image, layout, ratio);
}

class ImageBlockComponent extends StatefulWidget {
  const ImageBlockComponent({super.key, required this.viewModel, required this.store, this.onMenu});

  final ImageBlockViewModel viewModel;
  final ImageStore store;
  final void Function(String nodeId)? onMenu;

  @override
  State<ImageBlockComponent> createState() => _ImageBlockComponentState();
}

class _ImageBlockComponentState extends State<ImageBlockComponent>
    with ProxyDocumentComponent<ImageBlockComponent>, ProxyTextComposable, TapsIntoText<ImageBlockComponent> {
  final _textKey = GlobalKey();

  @override
  GlobalKey<State<StatefulWidget>> get childDocumentComponentKey => _textKey;

  @override
  TextComposable get childTextComposable => childDocumentComponentKey.currentState as TextComposable;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final scheme = Theme.of(context).colorScheme;
    final text = KeyedSubtree(
      key: Key('imageBlockText-${vm.nodeId}'),
      child: TextComponent(
        key: _textKey,
        text: vm.text,
        textStyleBuilder: vm.textStyleBuilder,
        metadata: const {'blockType': imageAttribution},
        textSelection: vm.selection,
        selectionColor: vm.selectionColor,
        highlightWhenEmpty: vm.highlightWhenEmpty,
      ),
    );
    final pic = GestureDetector(
      key: const Key('imageBlockMenu'),
      onTap: widget.onMenu == null ? null : () => widget.onMenu!(vm.nodeId),
      child: ClipRRect(
        key: Key('imageBlockPic-${vm.nodeId}'),
        borderRadius: BorderRadius.circular(8),
        child: AspectRatio(
          aspectRatio: 1 / vm.ratio.clamp(.1, 10),
          child: Image.file(
            widget.store.fileFor(vm.image),
            fit: BoxFit.cover,
            cacheWidth: 1200,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => ColoredBox(
              color: scheme.surfaceContainerHighest,
              child: Icon(LucideIcons.imageOff, color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
    return Padding(
      key: Key('imageBlock-${vm.nodeId}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: vm.layout == 'inline'
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [pic, const SizedBox(height: 4), text])
          : LayoutBuilder(
              builder: (context, box) {
                final side = [
                  SizedBox(width: box.maxWidth * .4, child: pic),
                  const SizedBox(width: 12),
                  Expanded(child: text),
                ];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: vm.layout == 'right' ? side.reversed.toList() : side,
                );
              },
            ),
    );
  }
}

/// The five places of an image, as chips: three in the text, two on the page.
List<Widget> imageLayoutChoices(
  BuildContext context, {
  required String current,
  required ValueChanged<String> onPick,
  bool onPage = true,
}) {
  final l = AppLocalizations.of(context);
  return [
    for (final (id, icon, label) in [
      ('inline', LucideIcons.rectangleHorizontal, l.imgInline),
      ('left', LucideIcons.panelLeft, l.imgLeft),
      ('right', LucideIcons.panelRight, l.imgRight),
      if (onPage) ('behind', LucideIcons.layers2, l.imgBehind),
      if (onPage) ('front', LucideIcons.layers, l.imgFront),
    ])
      ChoiceChip(
        key: Key('imgLayout-$id'),
        avatar: Icon(icon, size: 16),
        label: Text(label),
        selected: current == id,
        onSelected: (_) => onPick(id),
      ),
  ];
}
