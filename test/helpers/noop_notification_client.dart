import 'package:dude/features/notifications/data/notification_scheduler.dart';

/// No-op [LocalNotificationClient] for widget tests that mount [DudeApp].
class NoopNotificationClient implements LocalNotificationClient {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<bool> areAllowed() async => true;

  @override
  Future<bool> canBeExact() async => true;

  @override
  Future<void> requestExact() async {}

  @override
  Future<void> openSystemSettings() async {}

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
  }) async {}

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required String channelId,
    required String channelName,
    bool repeatDaily = false,
  }) async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> cancelAll() async {}
}
