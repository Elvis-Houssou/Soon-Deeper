import 'dart:async';

import '../data/note_repository.dart';

typedef NoteContent = ({String title, String plainText, String? documentJson, String? inkJson});

/// Debounced autosave: saves [debounce] after the last change, and at once
/// on [flush] / [dispose].
class NoteEditorController {
  NoteEditorController(this.repo, this.noteId, {this.debounce = const Duration(milliseconds: 600)});

  final NoteRepository repo;
  final String noteId;
  final Duration debounce;

  Timer? _timer;
  NoteContent Function()? _pending;

  /// True once something was typed (used to drop never-written new notes).
  bool get hasEdits => _edited;
  bool _edited = false;

  void onChanged({required String title, required String plainText, String? documentJson}) =>
      onChangedDeferred(() => (title: title, plainText: plainText, documentJson: documentJson, inkJson: null));

  /// Like [onChanged], but [read] runs only when saving: typing never waits
  /// for the document to be serialized.
  void onChangedDeferred(NoteContent Function() read) {
    _edited = true;
    _pending = read;
    _timer?.cancel();
    _timer = Timer(debounce, flush);
  }

  Future<void> flush() async {
    _timer?.cancel();
    final read = _pending;
    if (read == null) return;
    _pending = null;
    final p = read();
    await repo.saveContent(
      noteId,
      title: p.title,
      plainText: p.plainText,
      documentJson: p.documentJson,
      inkJson: p.inkJson,
    );
  }

  void dispose() => flush();
}
