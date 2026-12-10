import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lets the person save [bytes] under [fileName]; true when written.
typedef SaveBytes = Future<bool> Function(BuildContext context, Uint8List bytes, String fileName, String extension);

/// Lets the person pick a file; null when cancelled.
typedef PickBytes = Future<Uint8List?> Function(BuildContext context, String extension);

final saveBytesProvider = Provider<SaveBytes>(
  (ref) => (_, bytes, fileName, extension) async {
    // Android may kill the app behind the save dialog, leaving an empty file: the mark says so next launch.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(unfinishedSaveKey, fileName);
    try {
      return await FilePicker.saveFile(fileName: fileName, bytes: bytes) != null;
    } finally {
      await prefs.remove(unfinishedSaveKey);
    }
  },
);

/// File name of a save the app never came back from, read once at launch and cleared.
final unfinishedSaveProvider = FutureProvider<String?>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final name = prefs.getString(unfinishedSaveKey);
  if (name != null) await prefs.remove(unfinishedSaveKey);
  return name;
});

final pickBytesProvider = Provider<PickBytes>(
  (ref) => (_, extension) async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: [extension]);
    return file?.readAsBytes();
  },
);

/// `AAAA-MM-JJ` for file names.
String fileDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Prefs key holding the file name of a save in progress: still set at launch means it never finished.
const unfinishedSaveKey = 'unfinishedSave';
