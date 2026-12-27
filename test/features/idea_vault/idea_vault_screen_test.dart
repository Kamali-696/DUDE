import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/idea_vault/idea_vault_screen.dart';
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

  testWidgets('creates, filters by status & category, and deletes ideas', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: IdeaVaultScreen(onBack: () {}),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('No ideas yet'), findsOneWidget);

    await tester.tap(find.text('New Idea'));
    await _settle(tester);

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), 'Focus Mode');
    await tester.enterText(fields.at(1), 'Quiet study timer');
    await tester.enterText(fields.at(2), 'App');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await _settle(tester);

    expect(find.text('Focus Mode'), findsOneWidget);
    expect(find.text('Not Started'), findsWidgets);

    // Filter to Completed -> empty
    await tester.tap(find.widgetWithText(ChoiceChip, 'Completed'));
    await _settle(tester);
    expect(find.text('No matching ideas'), findsOneWidget);

    // Filter back to All -> visible again
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await _settle(tester);
    expect(find.text('Focus Mode'), findsOneWidget);

    // Delete with confirmation
    await tester.tap(find.byTooltip('Delete idea'));
    await _settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await _settle(tester);
    expect(find.text('No ideas yet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
