import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../attendance/providers/attendance_providers.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/providers/settings_providers.dart';
import '../../tasks/providers/tasks_providers.dart';
import '../../today/providers/today_providers.dart';
import '../data/morning_briefing_builder.dart';
import '../data/notification_scheduler.dart';
import '../data/personal_reminder.dart';

/// Platform notification client provider (override in tests with a fake).
final localNotificationClientProvider = Provider<LocalNotificationClient>((ref) {
  return FlutterLocalNotificationsClient();
});

/// Scheduler coordinating briefing, task, and personal reminder notifications.
final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  return NotificationScheduler(
    client: ref.watch(localNotificationClientProvider),
  );
});

/// Local JSON-backed repository for customizable personal reminders.
final personalRemindersRepositoryProvider =
    Provider<PersonalRemindersRepository>((ref) {
      return PersonalRemindersRepository(ref.watch(appDatabaseProvider));
    });

/// Manages customizable personal reminders and syncs their local schedules.
class PersonalRemindersNotifier extends AsyncNotifier<List<PersonalReminder>> {
  @override
  Future<List<PersonalReminder>> build() {
    return ref.watch(personalRemindersRepositoryProvider).loadAll();
  }

  Future<void> addReminder({
    required String title,
    required int hour,
    required int minute,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;

    final current = state.asData?.value ?? const <PersonalReminder>[];
    final nextId = current.isEmpty
        ? 1
        : (current.map((r) => r.id).reduce((a, b) => a > b ? a : b) + 1);
    final reminder = PersonalReminder(
      id: nextId,
      title: cleanTitle,
      hour: hour,
      minute: minute,
      enabled: true,
    );
    final updated = [...current, reminder];
    await ref.read(personalRemindersRepositoryProvider).saveAll(updated);
    state = AsyncValue.data(updated);

    final settings =
        ref.read(appSettingsProvider).asData?.value ?? const AppSettings();
    await ref
        .read(notificationSchedulerProvider)
        .syncPersonalReminder(reminder: reminder, settings: settings);
  }

  Future<void> toggleReminder(int id, {required bool enabled}) async {
    final current = state.asData?.value ?? const <PersonalReminder>[];
    PersonalReminder? changed;
    final updated = [
      for (final r in current)
        if (r.id == id) (changed = r.copyWith(enabled: enabled)) else r,
    ];
    await ref.read(personalRemindersRepositoryProvider).saveAll(updated);
    state = AsyncValue.data(updated);

    if (changed != null) {
      final settings =
          ref.read(appSettingsProvider).asData?.value ?? const AppSettings();
      await ref
          .read(notificationSchedulerProvider)
          .syncPersonalReminder(reminder: changed, settings: settings);
    }
  }

  Future<void> deleteReminder(int id) async {
    final current = state.asData?.value ?? const <PersonalReminder>[];
    final updated = current.where((r) => r.id != id).toList();
    await ref.read(personalRemindersRepositoryProvider).saveAll(updated);
    state = AsyncValue.data(updated);

    await ref.read(notificationSchedulerProvider).cancelPersonalReminder(id);
  }
}

final personalRemindersProvider =
    AsyncNotifierProvider<PersonalRemindersNotifier, List<PersonalReminder>>(
      PersonalRemindersNotifier.new,
    );

/// Automatically initializes and re-syncs local notification schedules whenever
/// settings, today's effective timetable/exceptions, tasks, attendance, or
/// personal reminders change — always rebuilding the morning briefing fresh.
final notificationSyncProvider = Provider<void>((ref) {
  // Deleted tasks no longer appear in the sync below, so their pending
  // reminders have to be cancelled explicitly.
  ref.listen(allTasksProvider, (previous, next) {
    final before = previous?.asData?.value;
    final after = next.asData?.value;
    if (before == null || after == null) return;
    final remaining = {for (final t in after) t.id};
    final scheduler = ref.read(notificationSchedulerProvider);
    for (final task in before) {
      if (!remaining.contains(task.id)) scheduler.cancelTaskReminder(task.id);
    }
  });

  final settings = ref.watch(appSettingsProvider).asData?.value;
  final sessions = ref.watch(todayEffectiveScheduleProvider).asData?.value;
  final subjects = ref.watch(allSubjectsProvider).asData?.value;
  final tasks = ref.watch(allTasksProvider).asData?.value;
  final stats = ref.watch(overallAttendanceStatsProvider).asData?.value;
  final reminders = ref.watch(personalRemindersProvider).asData?.value;
  final today = ref.watch(todayDateProvider);

  if (settings == null ||
      sessions == null ||
      subjects == null ||
      tasks == null ||
      stats == null ||
      reminders == null) {
    return;
  }

  final dueTasks = filterAndSortTodayTasks(tasks, today);
  final briefing = MorningBriefingBuilder.build(
    settings: settings,
    todaySessions: sessions,
    subjects: {for (final s in subjects) s.id: s},
    dueTasks: dueTasks,
    attendanceStats: stats,
  );

  final scheduler = ref.watch(notificationSchedulerProvider);
  Future.microtask(() async {
    await scheduler.syncAll(
      settings: settings,
      morningBriefing: briefing,
      tasks: tasks,
      personalReminders: reminders,
    );
  });
});
