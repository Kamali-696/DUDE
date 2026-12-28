import 'package:dude/core/utils/friendly_dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 28, 21, 30);

  test('due phrases deadlines by calendar day, not by hours', () {
    String due(DateTime d) => FriendlyDates.due(d, now: now);
    expect(due(DateTime(2026, 12, 28)), 'Due today');
    expect(due(DateTime(2026, 12, 29)), 'Due tomorrow');
    expect(due(DateTime(2026, 12, 27, 23)), 'Overdue by 1 day');
    expect(due(DateTime(2026, 12, 20)), 'Overdue by 8 days');
    expect(due(DateTime(2026, 12, 31)), 'Due Thu 31 Dec');
    expect(due(DateTime(2027, 1, 5)), 'Due Tue 5 Jan 2027');
  });
}
