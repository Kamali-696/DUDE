import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/features/notifications/data/notification_scheduler.dart';
import 'package:dude/features/notifications/providers/notification_providers.dart';
import 'package:dude/features/tasks/providers/tasks_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/noop_notification_client.dart';

class _RecordingClient extends NoopNotificationClient {
  final cancelled = <int>[];

  @override
  Future<void> cancel(int id) async => cancelled.add(id);
}

void main() {
  test('deleting a task cancels its pending reminder', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final client = _RecordingClient();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        localNotificationClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(db.close);
    addTearDown(container.dispose);
    container.listen(notificationSyncProvider, (_, _) {});

    final repo = container.read(tasksRepositoryProvider);
    final id = await repo.createTask(
      title: 'Report',
      deadline: DateTime.now().add(const Duration(days: 3)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(client.cancelled, isNot(contains(NotificationIds.forTask(id))));

    await repo.deleteTask(id);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(client.cancelled, contains(NotificationIds.forTask(id)));
  });
}
