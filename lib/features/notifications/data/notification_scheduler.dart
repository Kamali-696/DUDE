import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import '../../../core/platform/dude_platform.dart';
import '../../settings/data/settings_repository.dart';
import '../../tasks/data/task_times.dart';
import 'morning_briefing_builder.dart';
import 'personal_reminder.dart';

/// Stable notification ID partitions so different reminder types never collide.
abstract final class NotificationIds {
  /// The next [briefingDays] mornings use this and the ids after it.
  static const int morningBriefing = 1000;
  static const int briefingDays = 7;

  /// Daily fallback once those run out because the app wasn't opened.
  static const int briefingFallback = morningBriefing + briefingDays;
  static const int test = 1900;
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

  /// Whether the phone currently lets Dude show notifications.
  Future<bool> areAllowed();

  /// Whether reminders can arrive at the exact minute.
  Future<bool> canBeExact();
  Future<void> requestExact();

  /// Opens Dude's notification page in the phone's settings.
  Future<void> openSystemSettings();

  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
  });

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
  FlutterLocalNotificationsClient({this.platform = const DudePlatform()});

  final DudePlatform platform;

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    final zone = await platform.timeZone();
    if (zone != null) {
      try {
        tz.setLocalLocation(tz.getLocation(zone));
      } on tz.LocationNotFoundException {
        // Keep UTC: the first alarm is still at the right moment.
      }
    }
    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_notification',
    );
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings: settings);
    // Replaced by the `_v2` channels, which pop up on screen; Android never
    // lets an app raise the importance of an existing channel.
    for (final old in const [
      'dude_morning_briefing',
      'dude_task_reminders',
      'dude_personal_reminders',
    ]) {
      await _android?.deleteNotificationChannel(channelId: old);
    }
  }

  @override
  Future<bool> requestPermissions() async {
    await initialize();
    return await _android?.requestNotificationsPermission() ?? true;
  }

  @override
  Future<bool> areAllowed() async {
    await initialize();
    return await _android?.areNotificationsEnabled() ?? true;
  }

  @override
  Future<bool> canBeExact() async {
    await initialize();
    return await _android?.canScheduleExactNotifications() ?? true;
  }

  @override
  Future<void> requestExact() async {
    await initialize();
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> openSystemSettings() async {
    await initialize();
    await _android?.openAppNotificationSettings();
  }

  NotificationDetails _details(
    String channelId,
    String channelName,
    String body,
  ) => NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      importance: Importance.high,
      priority: Priority.high,
      // Lets a long briefing expand instead of being cut off.
      styleInformation: BigTextStyleInformation(body),
    ),
  );

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
  }) async {
    await initialize();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details(channelId, channelName, body),
    );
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
    final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzDate,
      notificationDetails: _details(channelId, channelName, body),
      androidScheduleMode: await canBeExact()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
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

  static const String briefingChannelId = 'dude_morning_briefing_v2';
  static const String briefingChannelName = 'Morning Briefing';
  static const String tasksChannelId = 'dude_task_reminders_v2';
  static const String tasksChannelName = 'Task Reminders';
  static const String personalChannelId = 'dude_personal_reminders_v2';
  static const String personalChannelName = 'Personal Reminders';

  /// Returns the next occurrence of [hour]:[minute] relative to [now].
  static DateTime nextDailyTime({
    required int hour,
    required int minute,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    if (today.isAfter(now)) return today;
    return DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  /// Schedules a briefing written for each of the next few mornings, plus a
  /// daily fallback after them, or cancels them all according to [settings].
  Future<void> syncMorningBriefing({
    required AppSettings settings,
    required MorningBriefingContent Function(DateTime day) briefingFor,
    DateTime? now,
  }) async {
    if (!settings.notificationsEnabled || !settings.morningBriefingEnabled) {
      for (var i = 0; i <= NotificationIds.briefingDays; i++) {
        await client.cancel(NotificationIds.morningBriefing + i);
      }
      return;
    }

    final first = nextDailyTime(
      hour: settings.morningBriefingHour,
      minute: settings.morningBriefingMinute,
      now: now ?? DateTime.now(),
    );
    for (var i = 0; i <= NotificationIds.briefingDays; i++) {
      final at = DateTime(
        first.year,
        first.month,
        first.day + i,
        first.hour,
        first.minute,
      );
      final isFallback = i == NotificationIds.briefingDays;
      final content = isFallback
          ? const MorningBriefingContent(
              title: 'Good morning from Dude',
              body: "Open Dude to see today's plan.",
            )
          : briefingFor(DateTime(at.year, at.month, at.day));
      await client.scheduleNotification(
        id: NotificationIds.morningBriefing + i,
        title: content.title,
        body: content.body,
        scheduledAt: at,
        channelId: briefingChannelId,
        channelName: briefingChannelName,
        repeatDaily: isFallback,
      );
    }
  }

  /// Schedules or cancels a deadline reminder for [task].
  ///
  /// Planned tasks remind when they start. Date-only deadlines (00:00) default
  /// to 9:00 AM on the due date.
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
    final start = task.startsAt;
    final scheduledAt =
        start ??
        (task.hasTime ? due : DateTime(due.year, due.month, due.day, 9, 0));
    final description = task.description.trim();

    if (!scheduledAt.isAfter(now ?? DateTime.now())) {
      await client.cancel(id);
      return;
    }

    await client.scheduleNotification(
      id: id,
      title: start == null
          ? 'Task Due: ${task.title}'
          : 'Time to start: ${task.title}',
      body: [
        if (start != null) task.timeLabel!,
        if (description.isNotEmpty)
          description
        else if (start == null)
          'Tap to review this task in Dude.',
      ].join('\n'),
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

  /// Shows a notification straight away so the user can see they work.
  Future<void> sendTest() => client.showNow(
    id: NotificationIds.test,
    title: 'Notifications are working',
    body: 'Dude will remind you just like this.',
    channelId: personalChannelId,
    channelName: personalChannelName,
  );

  Future<void> _queue = Future.value();
  int _latestSync = 0;

  /// Synchronizes the morning briefings, all task deadline reminders, and all
  /// personal reminders.
  ///
  /// Runs one at a time, and skips a run that newer data has replaced.
  Future<void> syncAll({
    required AppSettings settings,
    required MorningBriefingContent Function(DateTime day) briefingFor,
    required List<Task> tasks,
    required List<PersonalReminder> personalReminders,
    DateTime? now,
  }) {
    final ticket = ++_latestSync;
    return _queue = _queue.then((_) async {
      if (ticket != _latestSync) return;
      if (!settings.notificationsEnabled) {
        await _attempt(client.cancelAll);
        return;
      }

      final currentNow = now ?? DateTime.now();
      await _attempt(
        () => syncMorningBriefing(
          settings: settings,
          briefingFor: briefingFor,
          now: currentNow,
        ),
      );
      for (final task in tasks) {
        await _attempt(
          () =>
              syncTaskReminder(task: task, settings: settings, now: currentNow),
        );
      }
      for (final reminder in personalReminders) {
        await _attempt(
          () => syncPersonalReminder(
            reminder: reminder,
            settings: settings,
            now: currentNow,
          ),
        );
      }
    });
  }

  /// One reminder failing must not stop the rest.
  Future<void> _attempt(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Could not sync a notification: $error');
    }
  }
}
