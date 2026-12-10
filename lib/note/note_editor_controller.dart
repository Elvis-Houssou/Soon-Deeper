import 'dart:async';

import '../data/note_repository.dart';

/// Debounced autosave: saves [debounce] after the last change, and at once
/// on [flush] / [dispose].
class NoteEditorController {
  NoteEditorController(this.repo, this.noteId, {this.debounce = const Duration(milliseconds: 600)});

  final NoteRepository repo;
  final String noteId;
  final Duration debounce;

  Timer? _timer;
  ({String title, String plainText, String? documentJson})? _pending;

  /// True once something was typed (used to drop never-written new notes).
  bool get hasEdits => _edited;
  bool _edited = false;

  void onChanged({required String title, required String plainText, String? documentJson}) {
    _edited = true;
    _pending = (title: title, plainText: plainText, documentJson: documentJson);
    _timer?.cancel();
    _timer = Timer(debounce, flush);
  }

  Future<void> flush() async {
    _timer?.cancel();
    final p = _pending;
    if (p == null) return;
    _pending = null;
    await repo.saveContent(noteId, title: p.title, plainText: p.plainText, documentJson: p.documentJson);
  }

  void dispose() => flush();
}
