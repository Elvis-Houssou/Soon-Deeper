import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:uuid/uuid.dart';

final _refPattern = RegExp(r'^[A-Za-z0-9-]{1,64}(\.[a-z0-9]{1,5})?$');

/// A store file name: anything else (paths, `..`) never reaches the disk.
bool isValidImageRef(String ref) => _refPattern.hasMatch(ref);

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

  File fileFor(String ref) => File('${_dir.path}/${isValidImageRef(ref) ? ref : '_invalid_'}');

  Future<void> writeFile(String ref, List<int> bytes) async {
    if (!isValidImageRef(ref)) throw ArgumentError.value(ref, 'ref');
    await _dir.create(recursive: true);
    await fileFor(ref).writeAsBytes(bytes, flush: true);
  }

  Future<List<String>> listRefs() async {
    if (!await _dir.exists()) return [];
    return [
      await for (final f in _dir.list())
        if (f is File && isValidImageRef(f.uri.pathSegments.last)) f.uri.pathSegments.last,
    ]..sort();
  }

  /// Deletes files no note refers to (trash included) and older than [minAge]
  /// (a fresh import may not be saved in its note yet); returns how many.
  Future<int> collectGarbage(Set<String> referenced, {Duration minAge = Duration.zero}) async {
    if (!await _dir.exists()) return 0;
    final cutoff = DateTime.now().subtract(minAge);
    var n = 0;
    await for (final f in _dir.list()) {
      if (f is! File || referenced.contains(f.uri.pathSegments.last)) continue;
      try {
        if (minAge > Duration.zero && (await f.lastModified()).isAfter(cutoff)) continue;
        await f.delete();
        n++;
      } on FileSystemException catch (e) {
        debugPrint('collectGarbage: $e');
      }
    }
    return n;
  }
}
