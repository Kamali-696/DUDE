import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Persists picked/captured note images in app-managed local storage so they
/// remain accessible across app restarts even if temporary caches are cleared.
class NoteImageStorage {
  NoteImageStorage({Future<Directory> Function()? baseDirectoryProvider})
    : _baseDirectoryProvider =
          baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  static const String folderName = 'note_images';

  final Future<Directory> Function() _baseDirectoryProvider;
  int _counter = 0;

  /// Copies [sourceFile] into `<appDocs>/note_images/` and returns the
  /// persistent local path.
  Future<String> saveImage(XFile sourceFile) async {
    final baseDir = await _baseDirectoryProvider();
    final targetDir = Directory(
      '${baseDir.path}${Platform.pathSeparator}$folderName',
    );
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final ext = _safeExtension(sourceFile.name.isNotEmpty
        ? sourceFile.name
        : sourceFile.path);
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    _counter++;
    final fileName = 'note_${timestamp}_$_counter$ext';
    final targetPath = '${targetDir.path}${Platform.pathSeparator}$fileName';

    final bytes = await sourceFile.readAsBytes();
    final savedFile = File(targetPath);
    await savedFile.writeAsBytes(bytes, flush: true);
    return savedFile.path;
  }

  /// Safely removes an image file if it exists inside disk storage.
  Future<void> deleteImageFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  String _safeExtension(String nameOrPath) {
    final dotIndex = nameOrPath.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == nameOrPath.length - 1) {
      return '.jpg';
    }
    final ext = nameOrPath.substring(dotIndex).toLowerCase();
    // Guard against query strings or unexpected long suffixes.
    if (ext.length > 6 || !RegExp(r'^\.[a-z0-9]+$').hasMatch(ext)) {
      return '.jpg';
    }
    return ext;
  }
}

/// Abstract image acquisition interface so UI tests can substitute a fake
/// picker without invoking platform channels.
abstract class NoteImagePicker {
  Future<String?> pickFromCamera();
  Future<String?> pickFromGallery();
}

/// Production implementation backed by `image_picker` and [NoteImageStorage].
class DeviceNoteImagePicker implements NoteImagePicker {
  DeviceNoteImagePicker({
    ImagePicker? picker,
    required this.storage,
  }) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final NoteImageStorage storage;

  @override
  Future<String?> pickFromCamera() => _pick(ImageSource.camera);

  @override
  Future<String?> pickFromGallery() => _pick(ImageSource.gallery);

  Future<String?> _pick(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return null;
    return storage.saveImage(picked);
  }
}
