import 'dart:io';

import 'package:uuid/uuid.dart';

/// Image files of the notes, kept in the app's folder and named by uuid.
class ImageStore {
  ImageStore(this.root);

  final Directory root;

  Directory get _dir => Directory('${root.path}/images');

  /// Copies [path] into the store; returns its file name (the note's ref).
  Future<String> importFile(String path) async {
    final dot = path.lastIndexOf('.');
    final ext = dot < 0 || dot < path.lastIndexOf(Platform.pathSeparator) ? '' : path.substring(dot).toLowerCase();
    final ref = '${const Uuid().v4()}$ext';
    await _dir.create(recursive: true);
    await File(path).copy(fileFor(ref).path);
    return ref;
  }

  File fileFor(String ref) => File('${_dir.path}/$ref');

  /// Deletes files no note refers to (trash included); returns how many.
  Future<int> collectGarbage(Set<String> referenced) async {
    if (!await _dir.exists()) return 0;
    var n = 0;
    await for (final f in _dir.list()) {
      if (f is File && !referenced.contains(f.uri.pathSegments.last)) {
        await f.delete();
        n++;
      }
    }
    return n;
  }
}
