import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('aucune icône Material dans lib/', () {
    final hits = <String>[];
    final material = RegExp(r'(?<!Lucide)\bIcons\.');
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (material.hasMatch(lines[i])) hits.add('${f.path}:${i + 1}');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });
}
