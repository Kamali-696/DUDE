import 'package:drift/native.dart';
import 'package:dude/app/app.dart';
import 'package:dude/app/router/app_router.dart';
import 'package:dude/app/router/app_routes.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:dude/features/settings/data/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/noop_notification_client.dart';

void main() {
  testWidgets('the chosen appearance applies at once and is remembered', (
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
        child: DudeApp(
          router: AppRouter.createRouter(
            initialLocation: AppRoutes.settingsPath,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final (label, mode) in [
      ('Dark', ThemeMode.dark),
      ('Light', ThemeMode.light),
      ('Auto', ThemeMode.system),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        mode,
      );
      expect((await SettingsRepository(db).load()).themeMode, mode);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
