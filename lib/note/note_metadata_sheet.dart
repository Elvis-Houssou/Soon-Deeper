import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../app/settings.dart';
import '../data/models.dart';
import '../data/taxonomy_repository.dart';
import '../l10n/app_localizations.dart';
import '../library/library_controller.dart';

/// Category, themes, speakers (created on the fly), event and paper.
/// Every change is saved immediately.
class NoteMetadataSheet extends ConsumerStatefulWidget {
  const NoteMetadataSheet({super.key, required this.noteId});

  final String noteId;

  @override
  ConsumerState<NoteMetadataSheet> createState() => _NoteMetadataSheetState();
}

class _NoteMetadataSheetState extends ConsumerState<NoteMetadataSheet> {
  NoteDetail? _note;
  final _event = TextEditingController();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final n = await ref.read(noteRepositoryProvider).getNote(widget.noteId);
    if (!mounted || n == null) return;
    if (_note == null) _event.text = n.eventLabel ?? '';
    setState(() => _note = n);
  }

  @override
  void dispose() {
    _event.dispose();
    super.dispose();
  }

  Future<String?> _askName(String title) {
    final c = TextEditingController();
    final l = AppLocalizations.of(context);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(labelText: l.name),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(l.ok)),
        ],
      ),
    ).then((v) => (v == null || v.trim().isEmpty) ? null : v.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final note = _note;
    if (note == null) return const SizedBox(height: 200);
    final notes = ref.read(noteRepositoryProvider);
    final tax = ref.read(taxonomyRepositoryProvider);
    final cats = _flatten(ref.watch(categoryTreeProvider).value ?? const []);
    final themes = _flatten(ref.watch(themeTreeProvider).value ?? const []);
    final speakers = ref.watch(speakersProvider).value ?? const [];
    final text = Theme.of(context).textTheme;

    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleSmall),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            section(
              l.category,
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<String?>(
                      isExpanded: true,
                      value: cats.any((c) => c.$1.id == note.categoryId) ? note.categoryId : null,
                      items: [
                        DropdownMenuItem(value: null, child: Text(l.noCategory)),
                        for (final (n, depth) in cats)
                          DropdownMenuItem(value: n.id, child: Text('${'   ' * depth}${n.name}')),
                      ],
                      onChanged: (id) async {
                        await notes.setCategory(note.id, id);
                        _reload();
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: l.newCategory,
                    icon: const Icon(Icons.create_new_folder_outlined),
                    onPressed: () async {
                      final name = await _askName(l.newCategory);
                      if (name == null) return;
                      final id = await tax.addCategory(name, parentId: note.categoryId);
                      await notes.setCategory(note.id, id);
                      _reload();
                    },
                  ),
                ],
              ),
            ),
            section(
              l.themes,
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (t, _) in themes)
                    FilterChip(
                      label: Text(t.name),
                      selected: note.themeIds.contains(t.id),
                      onSelected: (on) async {
                        final ids = [...note.themeIds]..remove(t.id);
                        if (on) ids.add(t.id);
                        await notes.setThemes(note.id, ids);
                        _reload();
                      },
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: Text(l.newTheme),
                    onPressed: () async {
                      final name = await _askName(l.newTheme);
                      if (name == null) return;
                      final id = await tax.addTheme(name);
                      await notes.setThemes(note.id, [...note.themeIds, id]);
                      _reload();
                    },
                  ),
                ],
              ),
            ),
            section(
              l.speakers,
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in speakers)
                    FilterChip(
                      label: Text(s.name),
                      selected: note.speakerIds.contains(s.id),
                      onSelected: (on) async {
                        final ids = [...note.speakerIds]..remove(s.id);
                        if (on) ids.add(s.id);
                        await notes.setSpeakers(note.id, ids);
                        _reload();
                      },
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: Text(l.newSpeaker),
                    onPressed: () async {
                      final name = await _askName(l.newSpeaker);
                      if (name == null) return;
                      final id = await tax.addSpeaker(name);
                      await notes.setSpeakers(note.id, {...note.speakerIds, id}.toList());
                      _reload();
                    },
                  ),
                ],
              ),
            ),
            section(
              l.event,
              TextField(
                controller: _event,
                decoration: InputDecoration(hintText: l.eventHint, border: const OutlineInputBorder()),
                onChanged: (v) => notes.setEventLabel(note.id, v.trim().isEmpty ? null : v.trim()),
              ),
            ),
            section(
              l.paper,
              SegmentedButton<Paper>(
                segments: [
                  ButtonSegment(value: Paper.grid, label: Text(l.paperGrid), icon: const Icon(Icons.grid_4x4)),
                  ButtonSegment(value: Paper.blank, label: Text(l.paperBlank), icon: const Icon(Icons.crop_portrait)),
                ],
                selected: {note.paper},
                onSelectionChanged: (s) async {
                  await notes.setPaper(note.id, s.first);
                  _reload();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<(TreeNode, int)> _flatten(List<TreeNode> nodes, [int depth = 0]) => [
    for (final n in nodes) ...[(n, depth), ..._flatten(n.children, depth + 1)],
  ];
}
