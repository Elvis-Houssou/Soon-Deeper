import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../app/theme.dart';
import 'note_document.dart';

/// Text styles from block metadata: Révélation (Caveat 22, accent) and the
/// shadow / glow effects. Added to the note stylesheet.
StyleRule blockEffectsRule(ColorScheme scheme) {
  final accent = scheme.brightness == Brightness.light ? SdColors.teal : SdColors.aqua;
  return StyleRule(BlockSelector.all, (doc, node) {
    final shadows = switch (node.getMetadataValue('sdEffect')) {
      'shadow' => const [Shadow(color: Color(0x4D0B1530), blurRadius: 4, offset: Offset(1, 2))],
      'glow' => [Shadow(color: accent.withValues(alpha: 0.8), blurRadius: 10)],
      _ => null,
    };
    final revelation = node.getMetadataValue('sdStyle') == 'revelation';
    if (shadows == null && !revelation) return const {};
    return {
      Styles.textStyle: TextStyle(
        shadows: shadows,
        fontFamily: revelation ? 'Caveat' : null,
        fontSize: revelation ? 22 : null,
        color: revelation ? accent : null,
      ),
    };
  });
}

bool _boxed(DocumentNode n) =>
    n is ParagraphNode &&
    n.getMetadataValue('blockType') != verseAttribution &&
    (n.getMetadataValue('sdFrame') == true || n.getMetadataValue('sdStyle') == 'prayer');

/// Paragraphs with a frame (Cadre) or the Prière style get a box around them.
class BoxedParagraphComponentBuilder implements ComponentBuilder {
  const BoxedParagraphComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (!_boxed(node)) return null;
    final base = const ParagraphComponentBuilder().createViewModel(document, node) as ParagraphComponentViewModel;
    return BoxedParagraphViewModel(
        nodeId: node.id,
        text: base.text,
        textStyleBuilder: base.textStyleBuilder,
        selectionColor: base.selectionColor,
        framed: node.getMetadataValue('sdFrame') == true,
        prayer: node.getMetadataValue('sdStyle') == 'prayer',
      )
      ..blockType = base.blockType
      ..textAlignment = base.textAlignment
      ..textDirection = base.textDirection;
  }

  @override
  Widget? createComponent(SingleColumnDocumentComponentContext context, SingleColumnLayoutComponentViewModel vm) =>
      vm is BoxedParagraphViewModel ? BoxedParagraphComponent(key: context.componentKey, viewModel: vm) : null;
}

class BoxedParagraphViewModel extends ParagraphComponentViewModel {
  BoxedParagraphViewModel({
    required super.nodeId,
    required super.text,
    required super.textStyleBuilder,
    required super.selectionColor,
    super.opacity,
    required this.framed,
    required this.prayer,
  });

  bool framed;
  bool prayer;

  @override
  BoxedParagraphViewModel copy() => internalCopy(
    BoxedParagraphViewModel(
      nodeId: nodeId,
      text: text.copy(),
      textStyleBuilder: textStyleBuilder,
      selectionColor: selectionColor,
      opacity: opacity,
      framed: framed,
      prayer: prayer,
    ),
  ) as BoxedParagraphViewModel;

  @override
  bool operator ==(Object other) =>
      super == other && other is BoxedParagraphViewModel && framed == other.framed && prayer == other.prayer;

  @override
  int get hashCode => Object.hash(super.hashCode, framed, prayer);
}

class BoxedParagraphComponent extends StatefulWidget {
  const BoxedParagraphComponent({super.key, required this.viewModel});

  final BoxedParagraphViewModel viewModel;

  @override
  State<BoxedParagraphComponent> createState() => _BoxedParagraphComponentState();
}

class _BoxedParagraphComponentState extends State<BoxedParagraphComponent>
    with ProxyDocumentComponent<BoxedParagraphComponent>, ProxyTextComposable {
  final _inner = GlobalKey();

  @override
  GlobalKey<State<StatefulWidget>> get childDocumentComponentKey => _inner;

  @override
  TextComposable get childTextComposable => _inner.currentState as TextComposable;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final ink = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: vm.prayer ? SdColors.sage.withValues(alpha: 0.15) : null,
          border: vm.framed ? Border.all(color: ink, width: 1.5) : null,
          borderRadius: BorderRadius.circular(vm.prayer && !vm.framed ? 12 : 10),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (vm.prayer) const Padding(padding: EdgeInsets.only(right: 8, top: 2), child: Text('🙏')),
              Expanded(
                child: ParagraphComponent(key: _inner, viewModel: vm),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
