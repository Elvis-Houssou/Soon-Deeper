import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the person save [bytes] under [fileName]; true when written.
typedef SaveBytes = Future<bool> Function(BuildContext context, Uint8List bytes, String fileName, String extension);

/// Lets the person pick a file; null when cancelled.
typedef PickBytes = Future<Uint8List?> Function(BuildContext context, String extension);

final saveBytesProvider = Provider<SaveBytes>(
  (ref) =>
      (_, bytes, fileName, extension) async => await FilePicker.saveFile(fileName: fileName, bytes: bytes) != null,
);

final pickBytesProvider = Provider<PickBytes>(
  (ref) => (_, extension) async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: [extension]);
    return file?.readAsBytes();
  },
);

/// `AAAA-MM-JJ` for file names.
String fileDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
