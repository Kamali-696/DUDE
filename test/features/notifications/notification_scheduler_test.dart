import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/features/notifications/data/morning_briefing_builder.dart';
import 'package:dude/features/notifications/data/notification_scheduler.dart';
import 'package:dude/features/notifications/data/personal_reminder.dart';
import 'package:dude/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/noop_notification_client.dart';

class _ScheduledCall {
  const _ScheduledCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.repeatDaily,
  });

  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final bool repeatDaily;
}

class _FakeNotificationClient extends NoopNotificationClient {
  final Map<int, _ScheduledCall> scheduled = {};
  final List<int> cancelled = [];
  int cancelAllCalls = 0;
  int permissionRequests = 0;
  int? failingId;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String channelId,
    required String channelName,
    bool repeatDaily = false,
  }) async {
    if (id == failingId) throw StateError('refused');
    scheduled[id] = _ScheduledCall(
      id: id,
      title: title,
      body: body,
      scheduledAt: scheduledAt,
      repeatDaily: repeatDaily,
    );
  }

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    cancelled.add(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }
}

void main() {
  late _FakeNotificationClient client;
  late NotificationScheduler scheduler;
  final now = DateTime(2026, 12, 28, 8, 0);

  setUp(() {
    client = _FakeNotificationClient();
    scheduler = NotificationScheduler(client: client);
  });

  test('schedules daily morning briefing for next occurrence', () async {
    await scheduler.syncMorningBriefing(
      settings: const AppSettings(
        morningBriefingHour: 7,
        morningBriefingMinute: 30,
      ),
      briefingFor: (_) =>
          const MorningBriefingContent(title: 'Morning', body: 'Hello'),
      now: now,
    );

    final call = client.scheduled[NotificationIds.morningBriefing];
    expect(call, isNotNull);
    expect(call!.repeatDaily, isFalse);
    // 7:30 AM already passed at 8:00 AM -> scheduled for next day.
    expect(call.scheduledAt, DateTime(2026, 12, 29, 7, 30));
  });

  test(
    'cancels morning briefing when disabled globally or individually',
    () async {
      await scheduler.syncMorningBriefing(
        settings: const AppSettings(notificationsEnabled: false),
        briefingFor: (_) =>
            const MorningBriefingContent(title: 'Morning', body: 'Hello'),
        now: now,
      );
      expect(client.cancelled, contains(NotificationIds.morningBriefing));
      expect(client.scheduled, isEmpty);

      await scheduler.syncMorningBriefing(
        settings: const AppSettings(
          notificationsEnabled: true,
          morningBriefingEnabled: false,
        ),
        briefingFor: (_) =>
            const MorningBriefingContent(title: 'Morning', body: 'Hello'),
        now: now,
      );
      expect(client.scheduled, isEmpty);
    },
  );

  test(
    'schedules future task deadline reminder and cancels completed/past',
    () async {
      final futureTask = Task(
        id: 7,
        title: 'Project demo',
        description: 'Bring laptop',
        deadline: DateTime(2026, 12, 30), // date-only -> 9:00 AM
        priority: TaskPriority.high,
        isCompleted: false,
        createdAt: now,
        isArchived: false,
      );

      await scheduler.syncTaskReminder(
        task: futureTask,
        settings: const AppSettings(),
        now: now,
      );
      final call = client.scheduled[NotificationIds.forTask(7)];
      expect(call, isNotNull);
      expect(call!.scheduledAt, DateTime(2026, 12, 30, 9, 0));

      // Completing task cancels reminder.
      await scheduler.syncTaskReminder(
        task: futureTask.copyWith(isCompleted: true),
        settings: const AppSettings(),
        now: now,
      );
      expect(client.scheduled.containsKey(NotificationIds.forTask(7)), isFalse);
    },
  );

  test('schedules and cancels customizable personal reminders', () async {
    const reminder = PersonalReminder(
      id: 3,
      title: 'Hydrate',
      hour: 15,
      minute: 0,
    );
    await scheduler.syncPersonalReminder(
      reminder: reminder,
      settings: const AppSettings(),
      now: now,
    );
    final call = client.scheduled[NotificationIds.forPersonalReminder(3)];
    expect(call, isNotNull);
    expect(call!.repeatDaily, isTrue);
    expect(call.scheduledAt, DateTime(2026, 12, 28, 15, 0));

    await scheduler.syncPersonalReminder(
      reminder: reminder.copyWith(enabled: false),
      settings: const AppSettings(),
      now: now,
    );
    expect(
      client.scheduled.containsKey(NotificationIds.forPersonalReminder(3)),
      isFalse,
    );
  });

  test(
    'syncAll replaces briefing with fresh content and clears when disabled',
    () async {
      final task = Task(
        id: 1,
        title: 'Read ch 4',
        description: '',
        deadline: DateTime(2026, 12, 29, 10, 0),
        priority: TaskPriority.high,
        isCompleted: false,
        createdAt: now,
        isArchived: false,
      );
      const reminder = PersonalReminder(
        id: 2,
        title: 'Stretch',
        hour: 16,
        minute: 0,
      );

      await scheduler.syncAll(
        settings: const AppSettings(),
        briefingFor: (_) => const MorningBriefingContent(
          title: 'Morning',
          body: 'Initial schedule',
        ),
        tasks: [task],
        personalReminders: [reminder],
        now: now,
      );
      expect(
        client.scheduled[NotificationIds.morningBriefing]?.body,
        'Initial schedule',
      );
      expect(client.scheduled.containsKey(NotificationIds.forTask(1)), isTrue);
      expect(
        client.scheduled.containsKey(NotificationIds.forPersonalReminder(2)),
        isTrue,
      );

      // Re-sync with updated data -> briefing content refreshes immediately.
      await scheduler.syncAll(
        settings: const AppSettings(),
        briefingFor: (_) => const MorningBriefingContent(
          title: 'Morning',
          body: 'Updated with extra class',
        ),
        tasks: [task],
        personalReminders: [reminder],
        now: now,
      );
      expect(
        client.scheduled[NotificationIds.morningBriefing]?.body,
        'Updated with extra class',
      );

      // Disabling notifications globally cancels everything.
      await scheduler.syncAll(
        settings: const AppSettings(notificationsEnabled: false),
        briefingFor: (_) =>
            const MorningBriefingContent(title: 'Morning', body: 'Ignored'),
        tasks: [task],
        personalReminders: [reminder],
        now: now,
      );
      expect(client.cancelAllCalls, 1);
      expect(client.scheduled, isEmpty);
    },
  );

  test('writes a briefing for each morning, then a daily fallback', () async {
    await scheduler.syncMorningBriefing(
      settings: const AppSettings(),
      briefingFor: (day) =>
          MorningBriefingContent(title: 'Morning', body: '${day.day}'),
      now: now,
    );

    expect(client.scheduled, hasLength(NotificationIds.briefingDays + 1));
    // 7:00 has passed today, so the first is tomorrow; each has its own text.
    expect(client.scheduled[1000]!.scheduledAt, DateTime(2026, 12, 29, 7));
    expect(client.scheduled[1000]!.body, '29');
    expect(client.scheduled[1003]!.scheduledAt, DateTime(2027, 1, 1, 7));
    expect(client.scheduled[1003]!.body, '1');
    final fallback = client.scheduled[NotificationIds.briefingFallback]!;
    expect(fallback.repeatDaily, isTrue);
    expect(fallback.scheduledAt, DateTime(2027, 1, 5, 7));
  });

  test('one failing reminder does not stop the rest', () async {
    client.failingId = NotificationIds.morningBriefing;
    await scheduler.syncAll(
      settings: const AppSettings(),
      briefingFor: (_) => const MorningBriefingContent(title: 'M', body: 'B'),
      tasks: const [],
      personalReminders: const [
        PersonalReminder(id: 1, title: 'Stretch', hour: 16, minute: 0),
      ],
      now: now,
    );
    expect(
      client.scheduled.keys,
      contains(NotificationIds.forPersonalReminder(1)),
    );
  });

  test('a planned task reminds when it starts', () async {
    final client = _FakeNotificationClient();
    final task = Task(
      id: 9,
      title: 'Java revise',
      description: '',
      startsAt: DateTime(2027, 1, 5, 11, 30),
      deadline: DateTime(2027, 1, 5, 12, 30),
      priority: TaskPriority.medium,
      isCompleted: false,
      createdAt: DateTime(2027),
      isArchived: false,
    );
    await NotificationScheduler(client: client).syncTaskReminder(
      task: task,
      settings: const AppSettings(),
      now: DateTime(2027, 1, 5, 9),
    );
    final call = client.scheduled[NotificationIds.forTask(9)]!;
    expect(call.scheduledAt, DateTime(2027, 1, 5, 11, 30));
    expect(call.title, 'Time to start: Java revise');
    expect(call.body, '11:30 AM – 12:30 PM');
  });
}
