import 'package:drift/native.dart';
import 'package:dude/app/app.dart';
import 'package:dude/app/router/app_routes.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/theme/app_colors.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/noop_notification_client.dart';

void main() {
  testWidgets('DudeApp configures light, dark, and system themes with router', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          localNotificationClientProvider.overrideWithValue(
            NoopNotificationClient(),
          ),
        ],
        child: const DudeApp(),
      ),
    );
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.system);
    expect(materialApp.theme?.brightness, Brightness.light);
    expect(materialApp.darkTheme?.brightness, Brightness.dark);
    expect(materialApp.routerConfig, isNotNull);
    expect(
      materialApp.theme?.extension<DudeColors>()?.lavender,
      AppColors.lightLavender,
    );
    expect(
      materialApp.darkTheme?.extension<DudeColors>()?.lavender,
      AppColors.darkLavender,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('DudeApp starts on the Today dashboard with 5 nav tabs', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          localNotificationClientProvider.overrideWithValue(
            NoopNotificationClient(),
          ),
        ],
        child: const DudeApp(),
      ),
    );
    await tester.pumpAndSettle();

    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.selectedIndex, 0);
    expect(navBar.destinations.length, 5);

    expect(find.text("Today's Schedule"), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Attendance Overview'), 300);
    expect(find.text('Attendance Overview'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Upcoming Tasks'), 300);
    expect(find.text('Upcoming Tasks'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Quick Notes'), 300);
    expect(find.text('Quick Notes'), findsOneWidget);

    // Confirm secondary destinations are not inside the bottom bar.
    final navFinder = find.byType(NavigationBar);
    for (final label in ['Tasks', 'Idea Vault', 'MoodSpace', 'Settings']) {
      expect(
        find.descendant(of: navFinder, matching: find.text(label)),
        findsNothing,
      );
    }

    // Sanity check named route constants stay consistent.
    expect(AppRoutes.todayPath, '/today');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
