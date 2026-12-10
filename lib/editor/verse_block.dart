import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import '../verses/verse_style.dart';
import '../verses/verse_view.dart';
import 'note_document.dart';

VerseRef? verseRefOf(DocumentNode n) {
  final book = n.getMetadataValue('book'), chapter = n.getMetadataValue('chapter');
  if (book is! String || chapter is! int) return null;
  return VerseRef(book, chapter, n.getMetadataValue('verseStart') as int?, n.getMetadataValue('verseEnd') as int?);
}

/// Draws verse paragraphs with their [VerseStyle]: the full decoration while
/// the caret is elsewhere, the style's frame around editable text while editing.
class VerseComponentBuilder implements ComponentBuilder {
  const VerseComponentBuilder({required this.styleFor, required this.languageCode});

  final VerseStyle Function(String? styleId) styleFor;
  final String languageCode;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode || node.getMetadataValue('blockType') != verseAttribution) return null;
    final ref = verseRefOf(node);
    return VerseComponentViewModel(
      nodeId: node.id,
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      selectionColor: const Color(0x00000000),
      style: styleFor(node.getMetadataValue('styleId') as String?),
      refLabel: ref == null ? (node.getMetadataValue('refText') as String? ?? '') : formatVerseRef(ref, languageCode),
      scale: (node.getMetadataValue('verseScale') as num?)?.toDouble() ?? 1,
      width: (node.getMetadataValue('verseWidth') as num?)?.toDouble() ?? 1,
      align: node.getMetadataValue('verseAlign') as String? ?? 'start',
    );
  }

  @override
  Widget? createComponent(SingleColumnDocumentComponentContext context, SingleColumnLayoutComponentViewModel vm) =>
      vm is VerseComponentViewModel ? VerseComponent(key: context.componentKey, viewModel: vm) : null;
}

class VerseComponentViewModel extends ParagraphComponentViewModel {
  VerseComponentViewModel({
    required super.nodeId,
    required super.text,
    required super.textStyleBuilder,
    required super.selectionColor,
    super.opacity,
    required this.style,
    required this.refLabel,
    this.scale = 1,
    this.width = 1,
    this.align = 'start',
  }) : super(blockType: verseAttribution);

  VerseStyle style;
  String refLabel;

  /// Text size (1 = normal), share of the page width, and 'start' | 'center' | 'end'.
  double scale, width;
  String align;

  @override
  VerseComponentViewModel copy() => internalCopy(
    VerseComponentViewModel(
      nodeId: nodeId,
      text: text.copy(),
      textStyleBuilder: textStyleBuilder,
      selectionColor: selectionColor,
      opacity: opacity,
      style: style,
      refLabel: refLabel,
      scale: scale,
      width: width,
      align: align,
    ),
  ) as VerseComponentViewModel;

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is VerseComponentViewModel &&
      identical(style, other.style) &&
      refLabel == other.refLabel &&
      scale == other.scale &&
      width == other.width &&
      align == other.align;

  @override
  int get hashCode => Object.hash(super.hashCode, style, refLabel, scale, width, align);
}

class VerseComponent extends StatefulWidget {
  const VerseComponent({super.key, required this.viewModel});

  final VerseComponentViewModel viewModel;

  @override
  State<VerseComponent> createState() => _VerseComponentState();
}

class _VerseComponentState extends State<VerseComponent>
    with ProxyDocumentComponent<VerseComponent>, ProxyTextComposable, TapsIntoText<VerseComponent> {
  final _textKey = GlobalKey();

  @override
  GlobalKey<State<StatefulWidget>> get childDocumentComponentKey => _textKey;

  @override
  TextComposable get childTextComposable => childDocumentComponentKey.currentState as TextComposable;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final editing = VerseView(
      style: vm.style,
      refLabel: vm.refLabel,
      text: vm.text.toPlainText(),
      editableText: TextComponent(
        key: _textKey,
        text: vm.text,
        textAlign: vm.style.align,
        textStyleBuilder: vm.textStyleBuilder,
        metadata: const {'blockType': verseAttribution},
        textSelection: vm.selection,
        selectionColor: vm.selectionColor,
        highlightWhenEmpty: vm.highlightWhenEmpty,
      ),
    );
    final selected = vm.selection != null;
    // Not editing: the decorated verse on top of the invisible editable layout,
    // which keeps taps and caret placement working. The tree keeps the same
    // shape in both modes so the text layout is never rebuilt from scratch.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Align(
        alignment: switch (vm.align) {
          'center' => Alignment.center,
          'end' => Alignment.centerRight,
          _ => Alignment.centerLeft,
        },
        child: FractionallySizedBox(
          key: Key('verseBox-${vm.nodeId}'),
          widthFactor: vm.width.clamp(.3, 1),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(vm.scale.clamp(.5, 2))),
            child: Stack(
              children: [
                // Taps go to the editor, which places the caret through getPositionAtOffset.
                IgnorePointer(
                  child: Opacity(opacity: selected ? 1 : 0, child: editing),
                ),
                if (!selected)
                  IgnorePointer(
                    child: VerseView(style: vm.style, refLabel: vm.refLabel, text: vm.text.toPlainText()),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tap anywhere in the block (frame, label, picture, margins) lands in its text: nearest line, else its end.
mixin TapsIntoText<T extends StatefulWidget> on ProxyDocumentComponent<T> {
  @override
  NodePosition? getPositionAtOffset(Offset localOffset) {
    final box = childDocumentComponentKey.currentContext?.findRenderObject() as RenderBox?;
    final me = context.findRenderObject() as RenderBox?;
    if (box == null || me == null) return super.getPositionAtOffset(localOffset);
    final r = box.localToGlobal(Offset.zero, ancestor: me) & box.size;
    final clamped = Offset(
      localOffset.dx.clamp(r.left + 1, r.right - 1),
      localOffset.dy.clamp(r.top + 1, r.bottom - 1),
    );
    return super.getPositionAtOffset(clamped) ?? getEndPosition();
  }
}
