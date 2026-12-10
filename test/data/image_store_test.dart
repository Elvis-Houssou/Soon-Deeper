import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/data/image_store.dart';

void main() {
  test('importer puis ménage', () async {
    final tmp = await Directory.systemTemp.createTemp('sd_img');
    addTearDown(() => tmp.delete(recursive: true));
    final src = File('${tmp.path}/photo.PNG')..writeAsBytesSync([1, 2, 3]);
    final store = ImageStore(Directory('${tmp.path}/root'));
    final ref = await store.importFile(src.path);
    expect(ref, endsWith('.png'));
    expect(store.fileFor(ref).existsSync(), isTrue);
    expect(store.fileFor(ref).readAsBytesSync(), [1, 2, 3]);
    expect(await store.collectGarbage({ref}), 0);
    expect(store.fileFor(ref).existsSync(), isTrue);
    expect(await store.collectGarbage({}), 1);
    expect(store.fileFor(ref).existsSync(), isFalse);
    expect(await ImageStore(Directory('${tmp.path}/vide')).collectGarbage({}), 0);
  });

  test('ref invalide jamais sur le disque', () async {
    final tmp = await Directory.systemTemp.createTemp('sd_img');
    addTearDown(() => tmp.delete(recursive: true));
    final store = ImageStore(Directory('${tmp.path}/root'));
    expect(store.fileFor('../x').path, endsWith('_invalid_'));
    expect(store.fileFor('a/b.png').path, endsWith('_invalid_'));
    expect(isValidImageRef('3f2a-b.png'), isTrue);
    await expectLater(store.writeFile('..\\x', [1]), throwsArgumentError);
  });

  test('ménage : un fichier récent est épargné', () async {
    final tmp = await Directory.systemTemp.createTemp('sd_img');
    addTearDown(() => tmp.delete(recursive: true));
    final store = ImageStore(Directory('${tmp.path}/root'));
    await store.writeFile('neuve.png', [1]);
    expect(await store.collectGarbage({}, minAge: const Duration(minutes: 10)), 0);
    expect(store.fileFor('neuve.png').existsSync(), isTrue);
    expect(await store.collectGarbage({}), 1);
  });
}
