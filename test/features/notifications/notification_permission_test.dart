import 'package:drift/native.dart';
import 'package:dude/app/app.dart';
import 'package:dude/app/router/app_router.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/noop_notification_client.dart';

/// Behaves like Android 13+: blocked until the user agrees.
class _BlockedClient extends NoopNotificationClient {
  _BlockedClient({required this.userAgrees});

  bool userAgrees;
  bool allowed = false;
  int asked = 0;
  int openedSettings = 0;
  int shown = 0;

  @override
  Future<bool> areAllowed() async => allowed;

  @override
  Future<bool> requestPermissions() async {
    asked++;
    return allowed = userAgrees;
  }

  @override
  Future<void> openSystemSettings() async => openedSettings++;

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
  }) async => shown++;
}

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> open(
    WidgetTester tester,
    _BlockedClient client, {
    String at = '/today',
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          localNotificationClientProvider.overrideWithValue(client),
        ],
        child: DudeApp(router: AppRouter.createRouter(initialLocation: at)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('asks for permission on first open, and only once', (
    tester,
  ) async {
    final client = _BlockedClient(userAgrees: false);
    await open(tester, client);
    expect(client.asked, 1);
    await open(tester, client);
    expect(client.asked, 1);
    await close(tester);
  });

  testWidgets('Settings explains a block, fixes it, then sends a test', (
    tester,
  ) async {
    final client = _BlockedClient(userAgrees: false);
    await open(tester, client, at: '/settings');
    final warning = find.text('Your phone is blocking Dude');
    await tester.scrollUntilVisible(
      warning,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final allow = find.widgetWithText(FilledButton, 'Allow');

    // Refused again: fall back to the phone's settings page.
    await tester.ensureVisible(allow);
    await tester.pumpAndSettle();
    await tester.tap(allow);
    await tester.pumpAndSettle();
    expect(client.openedSettings, 1);
    expect(warning, findsOneWidget);

    client.userAgrees = true;
    await tester.tap(allow);
    await tester.pumpAndSettle();
    expect(warning, findsNothing);

    final test = find.text('Send a test notification');
    await tester.ensureVisible(test);
    await tester.pumpAndSettle();
    await tester.tap(test);
    await tester.pump();
    expect(client.shown, 1);
    await close(tester);
  });
}
