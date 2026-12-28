/// Human-friendly date labels ("Today", "Tomorrow", "Mon 5 Jan").
abstract final class FriendlyDates {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// Whole calendar days from [from] to [to], unaffected by DST.
  static int daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  static String short(DateTime date, {DateTime? now}) {
    final year = date.year == (now ?? DateTime.now()).year
        ? ''
        : ' ${date.year}';
    return '${_weekdays[date.weekday - 1]} ${date.day} '
        '${_months[date.month - 1]}$year';
  }

  static String? relative(DateTime date, {DateTime? now}) =>
      switch (daysBetween(now ?? DateTime.now(), date)) {
        0 => 'Today',
        1 => 'Tomorrow',
        -1 => 'Yesterday',
        _ => null,
      };

  static String dayWithRelative(DateTime date, {DateTime? now}) {
    final rel = relative(date, now: now);
    final base = short(date, now: now);
    return rel == null ? base : '$rel, $base';
  }

  /// Deadline phrasing for a pending task.
  static String due(DateTime deadline, {DateTime? now}) {
    final days = daysBetween(now ?? DateTime.now(), deadline);
    return switch (days) {
      0 => 'Due today',
      1 => 'Due tomorrow',
      -1 => 'Overdue by 1 day',
      < 0 => 'Overdue by ${-days} days',
      _ => 'Due ${short(deadline, now: now)}',
    };
  }
}
