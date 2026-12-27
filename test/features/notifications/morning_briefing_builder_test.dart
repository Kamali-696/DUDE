import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/daos/attendance_dao.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/features/attendance/data/attendance_repository.dart';
import 'package:dude/features/notifications/data/morning_briefing_builder.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:dude/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final math = const Subject(
    id: 1,
    name: 'Math',
    code: null,
    attendanceThreshold: 75.0,
    isArchived: false,
  );
  final os = const Subject(
    id: 2,
    name: 'OS',
    code: null,
    attendanceThreshold: 75.0,
    isArchived: false,
  );
  final sessions = const [
    EffectiveClassSession(
      subjectId: 1,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
      isLab: false,
      sourceType: 'regular',
    ),
    EffectiveClassSession(
      subjectId: 2,
      startTimeMinutes: 11 * 60,
      endTimeMinutes: 12 * 60,
      isLab: false,
      sourceType: 'regular',
    ),
  ];
  final dueTasks = [
    Task(
      id: 1,
      title: 'Submit OS lab',
      description: '',
      deadline: DateTime(2026, 12, 28, 17, 0),
      priority: TaskPriority.high,
      isCompleted: false,
      createdAt: DateTime(2026, 12, 27),
      isArchived: false,
    ),
  ];
  const stats = OverallAttendanceStats(
    overall: AttendanceSummary(present: 3, absent: 1, cancelled: 0, pending: 0),
    bySubject: [],
    defaultThreshold: 80.0,
  );

  test('includes schedule, free periods, tasks, attendance, and motivation', () {
    final content = MorningBriefingBuilder.build(
      settings: const AppSettings(minAttendanceThreshold: 80.0),
      todaySessions: sessions,
      subjects: {1: math, 2: os},
      dueTasks: dueTasks,
      attendanceStats: stats,
      motivationQuote: 'Keep going!',
    );

    expect(content.body, contains('Schedule: Math (9:00 AM), OS (11:00 AM)'));
    expect(content.body, contains('Free periods: 10:00 AM–11:00 AM'));
    expect(content.body, contains('Tasks (1 due): Submit OS lab'));
    expect(content.body, contains('Attendance: 75.0% (target 80%)'));
    expect(content.body, contains('Tip: Keep going!'));
  });

  test('respects disabled briefing content preferences', () {
    final content = MorningBriefingBuilder.build(
      settings: const AppSettings(
        briefingIncludeSchedule: false,
        briefingIncludeTasks: false,
        briefingIncludeAttendance: true,
        briefingIncludeMotivation: false,
      ),
      todaySessions: sessions,
      subjects: {1: math, 2: os},
      dueTasks: dueTasks,
      attendanceStats: stats,
    );

    expect(content.body, isNot(contains('Schedule:')));
    expect(content.body, isNot(contains('Free periods:')));
    expect(content.body, isNot(contains('Tasks')));
    expect(content.body, isNot(contains('Tip:')));
    expect(content.body, contains('Attendance: 75.0%'));
  });
}
