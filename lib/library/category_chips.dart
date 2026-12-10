import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/models.dart';
import '../data/taxonomy_repository.dart';
import '../l10n/app_localizations.dart';
import 'browse_sheet.dart';
import 'library_controller.dart';

/// Path from a root category down to [id], or null.
List<TreeNode>? categoryPath(List<TreeNode> nodes, String id) {
  for (final n in nodes) {
    if (n.id == id) return [n];
    final sub = categoryPath(n.children, id);
    if (sub != null) return [n, ...sub];
  }
  return null;
}

typedef _Chip = ({Key key, String label, bool on, VoidCallback onTap, IconData? icon});

/// One level of categories at a time (phones): drill down into a category,
/// come back up, or open everything with « Parcourir ».
class CategoryChips extends ConsumerStatefulWidget {
  const CategoryChips({super.key});

  @override
  ConsumerState<CategoryChips> createState() => _CategoryChipsState();
}

class _CategoryChipsState extends ConsumerState<CategoryChips> {
  final _stack = GlobalKey();
  final _keys = <Key, GlobalKey>{};
  Rect? _pill;
  bool _placed = false;

  void _measure(Key? on) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final box = on == null ? null : _keys[on]?.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stack.currentContext?.findRenderObject() as RenderBox?;
    final r = box == null || stack == null || !box.attached
        ? null
        : box.localToGlobal(Offset.zero, ancestor: stack) & box.size;
    if (r != _pill) {
      setState(() => _pill = r);
      if (r != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_placed) setState(() => _placed = true);
        });
      }
    }
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final filter = ref.watch(libraryFilterProvider);
    final notifier = ref.read(libraryFilterProvider.notifier);
    final roots = ref.watch(categoryTreeProvider).value ?? const <TreeNode>[];
    void pick(TreeNode? n) =>
        n == null ? notifier.clear() : notifier.select(NoteFilter(categoryId: n.id), title: n.name);

    final path = filter.categoryId == null ? null : categoryPath(roots, filter.categoryId!);
    if (filter.categoryId != null && path == null && ref.read(categoryTreeProvider).hasValue) {
      // The selected category was deleted: back to every note.
      WidgetsBinding.instance.addPostFrameCallback((_) => notifier.clear());
    }
    _Chip chip(String id, String label, bool on, VoidCallback onTap, [IconData? icon]) =>
        (key: Key(id), label: label, on: on, onTap: onTap, icon: icon);
    _Chip cat(TreeNode n) => chip('cat-${n.id}', n.name, n.id == filter.categoryId, () => pick(n));
    _Chip back(TreeNode? to) => chip('chipBack', to?.name ?? l.allChip, false, () => pick(to), LucideIcons.chevronLeft);
    _Chip all(TreeNode n) => chip('all-${n.id}', l.allOf(n.name), n.id == filter.categoryId, () => pick(n));
    TreeNode? at(int fromEnd) => path != null && path.length >= fromEnd ? path[path.length - fromEnd] : null;

    final chips = <_Chip>[
      if (!filter.isEmpty && filter.categoryId == null)
        chip('chipClear', notifier.title ?? '', true, notifier.clear, LucideIcons.x),
      // A category with children shows them; a leaf shows its siblings; a root leaf, the roots.
      if (path != null && path.last.children.isNotEmpty) ...[
        back(at(2)),
        all(path.last),
        ...path.last.children.map(cat),
      ] else if (path != null && path.length > 1) ...[
        back(at(3)),
        all(at(2)!),
        ...at(2)!.children.map(cat),
      ] else ...[
        chip('chipAll', l.allChip, filter.isEmpty, notifier.clear),
        ...roots.map(cat),
      ],
    ];
    final on = chips.where((c) => c.on).firstOrNull?.key;
    _measure(on);

    final scheme = Theme.of(context).colorScheme;
    final dur = _placed ? sdDur(context, SdMotion.base) : Duration.zero;
    return SizedBox(
      height: 60,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Stack(
          key: _stack,
          children: [
            if (_pill case final r?)
              AnimatedPositioned(
                duration: dur,
                curve: SdMotion.enter,
                left: r.left,
                top: r.top,
                width: r.width,
                height: r.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(SdRadius.chip)),
                ),
              ),
            Row(
              children: [
                for (final c in chips)
                  _ChipButton(
                    key: _keys.putIfAbsent(c.key, GlobalKey.new),
                    testKey: c.key,
                    label: c.label,
                    icon: c.icon,
                    selected: c.on,
                    onTap: c.onTap,
                  ),
                _ChipButton(
                  testKey: const Key('browse'),
                  label: l.browse,
                  icon: LucideIcons.listTree,
                  selected: false,
                  outlined: true,
                  onTap: () => showBrowseSheet(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({
    super.key,
    required this.testKey,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.outlined = false,
  });

  final Key testKey;
  final String label;
  final IconData? icon;
  final bool selected, outlined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        type: MaterialType.transparency,
        shape: StadiumBorder(side: outlined ? BorderSide(color: scheme.outlineVariant) : BorderSide.none),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: testKey,
          onTap: onTap,
          child: AnimatedDefaultTextStyle(
            duration: sdDur(context, SdMotion.base),
            style: TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w600, fontSize: 13.5, color: fg),
            child: Container(
              height: 36,
              padding: EdgeInsets.symmetric(horizontal: icon == null ? 15 : 12),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 5)],
                  Text(label),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
