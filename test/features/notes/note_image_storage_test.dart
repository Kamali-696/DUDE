import 'dart:io';

import 'package:dude/features/notes/data/note_image_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  late Directory tempRoot;
  late NoteImageStorage storage;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('dude_note_img_test_');
    storage = NoteImageStorage(baseDirectoryProvider: () async => tempRoot);
  });

  tearDown(() async {
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('copies picked images into app-managed note_images storage', () async {
    final source = File('${tempRoot.path}/temp_camera.png');
    await source.writeAsBytes(const [1, 2, 3, 4, 5]);

    final savedPath1 = await storage.saveImage(
      XFile(source.path, name: 'photo.png'),
    );
    final savedPath2 = await storage.saveImage(
      XFile(source.path, name: 'photo.png'),
    );

    expect(savedPath1, isNot(source.path));
    expect(savedPath1, isNot(savedPath2));
    expect(savedPath1, contains('note_images'));
    expect(savedPath1, endsWith('.png'));

    // Removing the temporary source must not affect the persisted copy.
    await source.delete();
    expect(await File(savedPath1).exists(), isTrue);
    expect(await File(savedPath1).readAsBytes(), [1, 2, 3, 4, 5]);

    // deleteImageFile removes the file and tolerates already-deleted paths.
    await storage.deleteImageFile(savedPath1);
    expect(await File(savedPath1).exists(), isFalse);
    await storage.deleteImageFile(savedPath1);
  });
}
