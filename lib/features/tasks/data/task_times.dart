import '../../../core/database/app_database.dart';
import '../../../core/utils/friendly_dates.dart';
import '../../schedule/data/schedule_repository.dart';

/// When a task happens, in words.
///
/// A deadline at 00:00 means "that day, no particular time".
extension TaskTimes on Task {
  bool get hasTime =>
      deadline != null && (deadline!.hour != 0 || deadline!.minute != 0);

  /// "11:30 AM – 12:30 PM", "11:59 PM", or null without a time.
  String? get timeLabel {
    if (!hasTime) return null;
    final end = _clock(deadline!);
    return startsAt == null ? end : '${_clock(startsAt!)} – $end';
  }

  bool isOverdue(DateTime now) {
    if (isCompleted || deadline == null) return false;
    return hasTime
        ? deadline!.isBefore(now)
        : FriendlyDates.daysBetween(now, deadline!) < 0;
  }

  /// "Today, 11:30 AM – 12:30 PM" or "Due tomorrow, 11:59 PM".
  String whenLabel(DateTime now) {
    final date = deadline!;
    final time = timeLabel;
    final late = FriendlyDates.daysBetween(now, date) < 0;
    final day = isCompleted
        ? FriendlyDates.short(date, now: now)
        : startsAt != null && !late
        ? FriendlyDates.relative(date, now: now) ??
              FriendlyDates.short(date, now: now)
        : FriendlyDates.due(date, now: now);
    return time == null || (late && !isCompleted) ? day : '$day, $time';
  }

  static String _clock(DateTime t) =>
      ScheduleRepository.formatMinutes(t.hour * 60 + t.minute);
}
