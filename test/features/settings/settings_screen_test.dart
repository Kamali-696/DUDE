import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_theme.dart';
import 'package:dude/features/settings/settings_screen.dart';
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

  testWidgets('updates threshold and notification/briefing toggles', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: SettingsScreen(onBack: () {}),
        ),
      ),
    );
    await _settle(tester);

    expect(find.text('75%'), findsOneWidget);

    // Update minimum attendance threshold to 80%
    await tester.tap(find.text('Minimum Attendance Threshold'));
    await _settle(tester);
    await tester.enterText(find.byType(TextFormField), '80');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    expect(find.text('80%'), findsOneWidget);

    // Toggle Enable Notifications off -> persists
    await tester.tap(find.text('Enable Notifications'));
    await _settle(tester);
    expect(await db.settingsDao.getValue('notifications_enabled'), 'false');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
