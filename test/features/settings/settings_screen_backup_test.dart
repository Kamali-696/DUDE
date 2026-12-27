import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:dude/features/settings/data/backup_file_service.dart';
import 'package:dude/features/settings/data/backup_repository.dart';
import 'package:dude/features/settings/providers/backup_providers.dart';
import 'package:dude/features/settings/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/noop_notification_client.dart';

class _FakeBackupFileService implements BackupFileService {
  _FakeBackupFileService({this.pickedJson});

  final String? pickedJson;
  String? lastSavedFileName;
  String? lastSavedJson;

  @override
  Future<bool> saveBackup({
    required String fileName,
    required String jsonContent,
  }) async {
    lastSavedFileName = fileName;
    lastSavedJson = jsonContent;
    return true;
  }

  @override
  Future<String?> pickBackup() async => pickedJson;
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpSettings(
    WidgetTester tester,
    _FakeBackupFileService fileService,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          localNotificationClientProvider.overrideWithValue(
            NoopNotificationClient(),
          ),
          backupFileServiceProvider.overrideWithValue(fileService),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: SettingsScreen(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<void> scrollTo(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(
      find.text(label),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('exports backup and shows success message', (tester) async {
    final fileService = _FakeBackupFileService();
    await pumpSettings(tester, fileService);

    await scrollTo(tester, 'Export Backup');
    await tester.tap(find.text('Export Backup'));
    await tester.pumpAndSettle();

    expect(fileService.lastSavedFileName, startsWith('dude_backup_'));
    expect(fileService.lastSavedJson, contains('"app": "dude"'));
    expect(find.textContaining('Backup exported as dude_backup_'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('rejects invalid backup file without altering existing data', (
    tester,
  ) async {
    await db
        .into(db.subjects)
        .insert(SubjectsCompanion.insert(name: 'Existing Subject'));

    final fileService = _FakeBackupFileService(pickedJson: '{"app":"wrong"}');
    await pumpSettings(tester, fileService);

    await scrollTo(tester, 'Restore Backup');
    await tester.tap(find.text('Restore Backup'));
    await tester.pumpAndSettle();

    expect(find.text('Restore Backup?'), findsNothing);
    expect(
      find.textContaining('Existing data was preserved.'),
      findsOneWidget,
    );
    final subjects = await db.select(db.subjects).get();
    expect(subjects.map((s) => s.name), ['Existing Subject']);

    await unmount(tester);
  });

  testWidgets('confirms restore before replacing data', (tester) async {
    final backupDb = AppDatabase.forTesting(NativeDatabase.memory());
    await backupDb
        .into(backupDb.subjects)
        .insert(SubjectsCompanion.insert(name: 'Restored Subject'));
    final validJson = await BackupRepository(backupDb).exportJson();
    await backupDb.close();

    await db
        .into(db.subjects)
        .insert(SubjectsCompanion.insert(name: 'Original Subject'));

    final fileService = _FakeBackupFileService(pickedJson: validJson);
    await pumpSettings(tester, fileService);

    // First cancel restore and verify original data stays intact.
    await scrollTo(tester, 'Restore Backup');
    await tester.tap(find.text('Restore Backup'));
    await tester.pumpAndSettle();

    expect(find.text('Restore Backup?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(
      (await db.select(db.subjects).get()).map((s) => s.name),
      ['Original Subject'],
    );

    // Now confirm restore and verify data is replaced.
    await tester.tap(find.text('Restore Backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();

    expect(
      (await db.select(db.subjects).get()).map((s) => s.name),
      ['Restored Subject'],
    );
    expect(find.textContaining('Backup restored'), findsOneWidget);

    await unmount(tester);
  });
}
