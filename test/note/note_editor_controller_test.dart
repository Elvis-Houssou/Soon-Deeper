import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/note/note_editor_controller.dart';

import '../helpers.dart';

void main() {
  test('enregistre après la pause de frappe', () {
    fakeAsync((fa) {
      final repo = FakeNoteRepository();
      final c = NoteEditorController(repo, 'n1');
      c.onChanged(title: 'T', plainText: 'a');
      c.onChanged(title: 'T', plainText: 'ab');
      fa.elapse(const Duration(milliseconds: 599));
      expect(repo.saves, isEmpty);
      fa.elapse(const Duration(milliseconds: 2));
      expect(repo.saves.single.plainText, 'ab');
    });
  });

  test('rien n’est perdu à la fermeture', () {
    fakeAsync((fa) {
      final repo = FakeNoteRepository();
      final c = NoteEditorController(repo, 'n1');
      c.onChanged(title: 'T', plainText: 'dernier mot');
      c.dispose();
      fa.flushMicrotasks();
      expect(repo.saves.single.plainText, 'dernier mot');
    });
  });

  test('flush sans changement n’enregistre rien', () {
    fakeAsync((fa) {
      final repo = FakeNoteRepository();
      final c = NoteEditorController(repo, 'n1');
      c.flush();
      c.onChanged(title: 'T', plainText: 'x');
      c.flush();
      c.flush();
      fa.elapse(const Duration(seconds: 1));
      expect(repo.saves, hasLength(1));
    });
  });

  test('le contenu différé n’est lu qu’à l’enregistrement, pas à chaque frappe', () {
    fakeAsync((fa) {
      final repo = FakeNoteRepository();
      final c = NoteEditorController(repo, 'n1');
      var reads = 0;
      for (final text in ['a', 'ab', 'abc']) {
        c.onChangedDeferred(() {
          reads++;
          return (title: 'T', plainText: text, documentJson: '{}', inkJson: null);
        });
      }
      expect(reads, 0);
      fa.elapse(const Duration(milliseconds: 601));
      expect(reads, 1);
      expect(repo.saves.single.plainText, 'abc');
      expect(c.hasEdits, isTrue);
    });
  });

  test('l’encre seule compte comme une modification et est enregistrée', () {
    fakeAsync((fa) {
      final repo = FakeNoteRepository();
      final c = NoteEditorController(repo, 'n1');
      c.onChangedDeferred(() => (title: '', plainText: '', documentJson: null, inkJson: '{"v":1}'));
      expect(c.hasEdits, isTrue);
      fa.elapse(const Duration(milliseconds: 601));
      expect(repo.saves.single.inkJson, '{"v":1}');
    });
  });
}
