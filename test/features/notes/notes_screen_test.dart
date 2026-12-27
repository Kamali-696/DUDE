import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/notes/data/note_image_storage.dart';
import 'package:dude/features/notes/notes_screen.dart';
import 'package:dude/features/notes/providers/notes_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeNoteImagePicker implements NoteImagePicker {
  int _cam = 0;
  int _gal = 0;

  @override
  Future<String?> pickFromCamera() async => '/app_docs/note_images/cam_${++_cam}.jpg';

  @override
  Future<String?> pickFromGallery() async => '/app_docs/note_images/gal_${++_gal}.png';
}

class _FakeNoteImageStorage extends NoteImageStorage {
  final List<String> deletedPaths = [];

  @override
  Future<void> deleteImageFile(String path) async {
    deletedPaths.add(path);
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  late AppDatabase db;
  late _FakeNoteImageStorage fakeStorage;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeStorage = _FakeNoteImageStorage();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'supports Camera and Gallery, enforces 3-image limit, removes unsaved '
    'images, searches, and confirms delete',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            noteImagePickerProvider.overrideWithValue(_FakeNoteImagePicker()),
            noteImageStorageProvider.overrideWithValue(fakeStorage),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const NotesScreen(),
          ),
        ),
      );
      await _settle(tester);

      expect(find.text('No notes yet'), findsOneWidget);

      // Open New Note dialog.
      await tester.tap(find.text('New Note'));
      await _settle(tester);

      // Confirm manual file-path field has been removed.
      expect(find.text('Local image path'), findsNothing);

      final dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );
      expect(dialogFields, findsNWidgets(2));
      await tester.enterText(dialogFields.at(0), 'Study Checklist');
      await tester.enterText(dialogFields.at(1), 'Revise SQLite joins');

      final cameraBtn = find.widgetWithText(OutlinedButton, 'Camera');
      final galleryBtn = find.widgetWithText(OutlinedButton, 'Gallery');

      // Add 1 camera + 2 gallery images = 3 combined limit.
      await tester.ensureVisible(cameraBtn);
      await tester.tap(cameraBtn);
      await tester.pump();
      expect(find.text('Images (1/3)'), findsOneWidget);

      await tester.ensureVisible(galleryBtn);
      await tester.tap(galleryBtn);
      await tester.pump();
      await tester.ensureVisible(galleryBtn);
      await tester.tap(galleryBtn);
      await tester.pump();

      expect(find.text('Images (3/3)'), findsOneWidget);
      expect(find.text('Limit reached (3 images max).'), findsOneWidget);

      // Both Camera and Gallery must be disabled at limit.
      expect(tester.widget<OutlinedButton>(cameraBtn).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(galleryBtn).onPressed, isNull);

      // Remove one unsaved image -> re-enables picker and deletes temp file.
      final removeButtons = find.byTooltip('Remove image');
      await tester.ensureVisible(removeButtons.last);
      await tester.tap(removeButtons.last);
      await tester.pump();
      expect(find.text('Images (2/3)'), findsOneWidget);
      expect(fakeStorage.deletedPaths, ['/app_docs/note_images/gal_2.png']);
      expect(tester.widget<OutlinedButton>(cameraBtn).onPressed, isNotNull);

      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await _settle(tester);

      expect(find.text('Study Checklist'), findsOneWidget);
      expect(find.text('2/3 images'), findsOneWidget);

      // Search filters notes.
      final searchField = find.byType(TextFormField).first;
      await tester.enterText(searchField, 'nomatch');
      await tester.pump();
      expect(find.text('No matching notes'), findsOneWidget);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump();
      expect(find.text('Study Checklist'), findsOneWidget);

      // Cancel delete keeps note intact.
      await tester.tap(find.byTooltip('Delete note'));
      await _settle(tester);
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(find.text('Study Checklist'), findsOneWidget);

      // Confirm delete removes note.
      await tester.tap(find.byTooltip('Delete note'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await _settle(tester);
      expect(find.text('No notes yet'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
