/// Allowed string values for constrained database columns.
///
/// Storing readable strings (like `'present'` or `'in_progress'`) instead of
/// brittle integer indices makes SQL inspection, migrations, and debugging much
/// easier while still giving Dart code compile-time safety.
abstract final class AttendanceStatus {
  static const String pending = 'pending';
  static const String present = 'present';
  static const String absent = 'absent';
  static const String cancelled = 'cancelled';

  static const Set<String> all = {pending, present, absent, cancelled};
}

abstract final class TimetableExceptionType {
  static const String substitute = 'substitute';
  static const String extra = 'extra';
  static const String rescheduled = 'rescheduled';
  static const String cancelled = 'cancelled';

  static const Set<String> all = {substitute, extra, rescheduled, cancelled};
}

abstract final class IdeaStatus {
  static const String inbox = 'inbox';
  static const String planned = 'planned';
  static const String inProgress = 'in_progress';
  static const String completed = 'completed';

  static const Set<String> all = {inbox, planned, inProgress, completed};
}

abstract final class IdeaPriority {
  static const String low = 'low';
  static const String medium = 'medium';
  static const String high = 'high';

  static const Set<String> all = {low, medium, high};
}

abstract final class TaskPriority {
  static const String low = 'low';
  static const String medium = 'medium';
  static const String high = 'high';

  static const Set<String> all = {low, medium, high};
}
