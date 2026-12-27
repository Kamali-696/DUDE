import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/notes/notes_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('creates, searches, enforces 3-image limit, and confirms delete', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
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

    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogFields.at(0), 'Study Checklist');
    await tester.enterText(dialogFields.at(1), 'Revise SQLite joins');

    // Attach 3 images and confirm limit reached.
    for (var i = 1; i <= 3; i++) {
      await tester.ensureVisible(dialogFields.at(2));
      await tester.enterText(dialogFields.at(2), '/notes/img$i.png');
      final addImageBtn = find.byTooltip('Add image');
      await tester.ensureVisible(addImageBtn);
      await tester.tap(addImageBtn);
      await tester.pump();
    }
    expect(find.text('Images (3/3)'), findsOneWidget);
    expect(find.text('Limit reached (3 images max).'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await _settle(tester);

    expect(find.text('Study Checklist'), findsOneWidget);
    expect(find.text('3/3 images'), findsOneWidget);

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
    expect(find.text('Delete Note'), findsOneWidget);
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
  });
}
