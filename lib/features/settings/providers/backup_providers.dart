import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/backup_file_service.dart';
import '../data/backup_repository.dart';

/// Repository provider for exporting and restoring Dude's local Drift database.
final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  return BackupRepository(ref.watch(appDatabaseProvider));
});

/// File dialog provider overridable in tests.
final backupFileServiceProvider = Provider<BackupFileService>((ref) {
  return const FilePickerBackupFileService();
});
