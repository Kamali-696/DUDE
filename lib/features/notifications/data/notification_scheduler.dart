import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import '../../settings/data/settings_repository.dart';
import 'morning_briefing_builder.dart';
import 'personal_reminder.dart';

/// Stable notification ID partitions so different reminder types never collide.
abstract final class NotificationIds {
  static const int morningBriefing = 1000;
  static const int taskBase = 2000;
  static const int personalReminderBase = 3000;

  static int forTask(int taskId) => taskBase + taskId;
  static int forPersonalReminder(int reminderId) =>
      personalReminderBase + reminderId;
}

/// Thin wrapper around platform notification scheduling so unit tests can
/// substitute a fake client without platform channels.
abstract class LocalNotificationClient {
  Future<void> initialize();

  /// Requests OS notification permission where required (e.g. Android 13+).
  Future<bool> requestPermissions();

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String channelId,
    required String channelName,
    bool repeatDaily = false,
  });

  Future<void> cancel(int id);
  Future<void> cancelAll();
}

/// Production Android-friendly client powered by `flutter_local_notifications`.
class FlutterLocalNotificationsClient implements LocalNotificationClient {
  FlutterLocalNotificationsClient([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_notification',
    );
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermissions() async {
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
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
    await initialize();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );
    final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
    );
  }

  @override
  Future<void> cancel(int id) async {
    await initialize();
    await _plugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }
}

/// Coordinates scheduling and cancellation of Dude's local Android
/// notifications while strictly respecting user preferences in [AppSettings].
class NotificationScheduler {
  NotificationScheduler({required this.client});

  final LocalNotificationClient client;

  static const String briefingChannelId = 'dude_morning_briefing';
  static const String briefingChannelName = 'Morning Briefing';
  static const String tasksChannelId = 'dude_task_reminders';
  static const String tasksChannelName = 'Task Reminders';
  static const String personalChannelId = 'dude_personal_reminders';
  static const String personalChannelName = 'Personal Reminders';

  /// Returns the next occurrence of [hour]:[minute] relative to [now].
  static DateTime nextDailyTime({
    required int hour,
    required int minute,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    if (today.isAfter(now)) return today;
    return today.add(const Duration(days: 1));
  }

  /// Schedules or cancels the daily morning briefing according to [settings].
  Future<void> syncMorningBriefing({
    required AppSettings settings,
    required MorningBriefingContent content,
    DateTime? now,
  }) async {
    if (!settings.notificationsEnabled || !settings.morningBriefingEnabled) {
      await client.cancel(NotificationIds.morningBriefing);
      return;
    }

    final scheduledAt = nextDailyTime(
      hour: settings.morningBriefingHour,
      minute: settings.morningBriefingMinute,
      now: now ?? DateTime.now(),
    );

    await client.scheduleNotification(
      id: NotificationIds.morningBriefing,
      title: content.title,
      body: content.body,
      scheduledAt: scheduledAt,
      channelId: briefingChannelId,
      channelName: briefingChannelName,
      repeatDaily: true,
    );
  }

  /// Schedules or cancels a deadline reminder for [task].
  ///
  /// Date-only deadlines (00:00) default to 9:00 AM on the due date.
  Future<void> syncTaskReminder({
    required Task task,
    required AppSettings settings,
    DateTime? now,
  }) async {
    final id = NotificationIds.forTask(task.id);
    if (!settings.notificationsEnabled ||
        task.isCompleted ||
        task.isArchived ||
        task.deadline == null) {
      await client.cancel(id);
      return;
    }

    final due = task.deadline!;
    final scheduledAt = (due.hour == 0 && due.minute == 0)
        ? DateTime(due.year, due.month, due.day, 9, 0)
        : due;

    if (!scheduledAt.isAfter(now ?? DateTime.now())) {
      await client.cancel(id);
      return;
    }

    await client.scheduleNotification(
      id: id,
      title: 'Task Due: ${task.title}',
      body: task.description.trim().isNotEmpty
          ? task.description.trim()
          : 'Tap to review this task in Dude.',
      scheduledAt: scheduledAt,
      channelId: tasksChannelId,
      channelName: tasksChannelName,
    );
  }

  /// Schedules or cancels a customizable daily [PersonalReminder].
  Future<void> syncPersonalReminder({
    required PersonalReminder reminder,
    required AppSettings settings,
    DateTime? now,
  }) async {
    final id = NotificationIds.forPersonalReminder(reminder.id);
    if (!settings.notificationsEnabled || !reminder.enabled) {
      await client.cancel(id);
      return;
    }

    final scheduledAt = nextDailyTime(
      hour: reminder.hour,
      minute: reminder.minute,
      now: now ?? DateTime.now(),
    );

    await client.scheduleNotification(
      id: id,
      title: reminder.title,
      body: 'Personal reminder from Dude.',
      scheduledAt: scheduledAt,
      channelId: personalChannelId,
      channelName: personalChannelName,
      repeatDaily: true,
    );
  }

  Future<void> cancelPersonalReminder(int reminderId) {
    return client.cancel(NotificationIds.forPersonalReminder(reminderId));
  }

  Future<void> cancelTaskReminder(int taskId) {
    return client.cancel(NotificationIds.forTask(taskId));
  }

  Future<void> cancelAll() => client.cancelAll();

  /// Requests notification permissions when notifications are enabled.
  Future<bool> requestPermissions() => client.requestPermissions();

  /// Synchronizes morning briefing (built fresh from current data), all task
  /// deadline reminders, and all personal reminders.
  Future<void> syncAll({
    required AppSettings settings,
    required MorningBriefingContent morningBriefing,
    required List<Task> tasks,
    required List<PersonalReminder> personalReminders,
    DateTime? now,
  }) async {
    if (!settings.notificationsEnabled) {
      await client.cancelAll();
      return;
    }

    final currentNow = now ?? DateTime.now();
    await syncMorningBriefing(
      settings: settings,
      content: morningBriefing,
      now: currentNow,
    );
    for (final task in tasks) {
      await syncTaskReminder(task: task, settings: settings, now: currentNow);
    }
    for (final reminder in personalReminders) {
      await syncPersonalReminder(
        reminder: reminder,
        settings: settings,
        now: currentNow,
      );
    }
  }
}
