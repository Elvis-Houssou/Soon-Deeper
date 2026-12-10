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
  }) : super(blockType: verseAttribution);

  VerseStyle style;
  String refLabel;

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
    ),
  ) as VerseComponentViewModel;

  @override
  bool operator ==(Object other) =>
      super == other && other is VerseComponentViewModel && identical(style, other.style) && refLabel == other.refLabel;

  @override
  int get hashCode => Object.hash(super.hashCode, style, refLabel);
}

class VerseComponent extends StatefulWidget {
  const VerseComponent({super.key, required this.viewModel});

  final VerseComponentViewModel viewModel;

  @override
  State<VerseComponent> createState() => _VerseComponentState();
}

class _VerseComponentState extends State<VerseComponent>
    with ProxyDocumentComponent<VerseComponent>, ProxyTextComposable {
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
      child: Stack(
        children: [
          Opacity(opacity: selected ? 1 : 0, child: editing),
          if (!selected)
            IgnorePointer(
              child: VerseView(style: vm.style, refLabel: vm.refLabel, text: vm.text.toPlainText()),
            ),
        ],
      ),
    );
  }
}
