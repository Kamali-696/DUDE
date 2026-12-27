import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Abstraction over platform file save/open dialogs so backup/restore UI stays
/// decoupled from `file_picker` and can be tested deterministically.
abstract class BackupFileService {
  /// Prompts the user to save [bytes] as [fileName].
  ///
  /// Returns `true` if saved, or `false` if the user cancelled.
  Future<bool> saveBackup({
    required String fileName,
    required String jsonContent,
  });

  /// Prompts the user to pick a JSON backup file.
  ///
  /// Returns the file's UTF-8 text contents, or `null` if cancelled.
  Future<String?> pickBackup();
}

/// Local-only [BackupFileService] backed by `file_picker` (Storage Access
/// Framework on Android — no cloud or extra permissions required).
class FilePickerBackupFileService implements BackupFileService {
  const FilePickerBackupFileService();

  @override
  Future<bool> saveBackup({
    required String fileName,
    required String jsonContent,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));
    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Export Dude Backup',
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
    );
    return savedUri != null;
  }

  @override
  Future<String?> pickBackup() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Select Dude Backup File',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return utf8.decode(bytes);
  }
}
