import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/features/attendance/data/attendance_repository.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:dude/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('returns sensible defaults including 75% threshold and 7:00 AM', () async {
    final settings = await repo.load();
    expect(settings.minAttendanceThreshold, 75.0);
    expect(settings.morningBriefingHour, 7);
    expect(settings.morningBriefingMinute, 0);
    expect(settings.notificationsEnabled, isTrue);
    expect(settings.morningBriefingEnabled, isTrue);
    expect(settings.briefingIncludeSchedule, isTrue);
    expect(settings.briefingIncludeTasks, isTrue);
    expect(settings.briefingIncludeAttendance, isTrue);
    expect(settings.briefingIncludeMotivation, isTrue);
  });

  test('persists threshold, briefing time, notification and content flags', () async {
    await repo.setMinAttendanceThreshold(85.0);
    await repo.setMorningBriefingTime(hour: 6, minute: 30);
    await repo.setBool(SettingsKeys.notificationsEnabled, false);
    await repo.setBool(SettingsKeys.briefingIncludeMotivation, false);

    final loaded = await repo.load();
    expect(loaded.minAttendanceThreshold, 85.0);
    expect(loaded.morningBriefingHour, 6);
    expect(loaded.morningBriefingMinute, 30);
    expect(loaded.notificationsEnabled, isFalse);
    expect(loaded.briefingIncludeMotivation, isFalse);
  });

  test('rejects invalid threshold and briefing times', () async {
    await expectLater(
      () => repo.setMinAttendanceThreshold(-1),
      throwsA(isA<SettingsValidationException>()),
    );
    await expectLater(
      () => repo.setMinAttendanceThreshold(101),
      throwsA(isA<SettingsValidationException>()),
    );
    await expectLater(
      () => repo.setMorningBriefingTime(hour: 25, minute: 0),
      throwsA(isA<SettingsValidationException>()),
    );
  });

  test('configured minimum attendance threshold drives overall status', () async {
    final scheduleRepo = ScheduleRepository(db);
    final attendanceRepo = AttendanceRepository(db);
    final subjectId = await scheduleRepo.createSubject(name: 'Math');
    final d1 = DateTime(2026, 12, 28);
    final d2 = DateTime(2027, 1, 4);

    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1,
      subjectId: subjectId,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
    );
    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1,
      subjectId: subjectId,
      startTimeMinutes: 10 * 60,
      endTimeMinutes: 11 * 60,
    );
    final sessions1 = await scheduleRepo.getEffectiveScheduleForDate(d1);
    final sessions2 = await scheduleRepo.getEffectiveScheduleForDate(d2);

    // 3 present, 1 absent -> 75.0%
    await attendanceRepo.markAttendance(
      date: d1,
      session: sessions1[0],
      status: AttendanceStatus.present,
    );
    await attendanceRepo.markAttendance(
      date: d1,
      session: sessions1[1],
      status: AttendanceStatus.present,
    );
    await attendanceRepo.markAttendance(
      date: d2,
      session: sessions2[0],
      status: AttendanceStatus.present,
    );
    await attendanceRepo.markAttendance(
      date: d2,
      session: sessions2[1],
      status: AttendanceStatus.absent,
    );

    final subjects = await scheduleRepo.getSubjects();
    final records = await attendanceRepo.watchAllRecords().first;

    final atDefault = AttendanceRepository.computeStats(
      subjects: subjects,
      records: records,
      defaultThreshold: 75.0,
    );
    expect(atDefault.overall.percentage, 75.0);
    expect(atDefault.meetsThreshold, isTrue);

    final atStricter = AttendanceRepository.computeStats(
      subjects: subjects,
      records: records,
      defaultThreshold: 80.0,
    );
    expect(atStricter.meetsThreshold, isFalse);
    // Subject with NULL threshold follows global 80% threshold.
    expect(atStricter.bySubject.single.effectiveThreshold, 80.0);
    expect(atStricter.bySubject.single.meetsThreshold, isFalse);

    // Explicit 75% override stays 75% even when global threshold is 80%!
    final explicit75 = subjects.single.copyWith(
      attendanceThreshold: const Value(75.0),
    );
    final withExplicit75 = AttendanceRepository.computeStats(
      subjects: [explicit75],
      records: records,
      defaultThreshold: 80.0,
    );
    expect(withExplicit75.bySubject.single.effectiveThreshold, 75.0);
    expect(withExplicit75.bySubject.single.meetsThreshold, isTrue);

    // Explicit 70% override is also preserved.
    final customSubject = subjects.single.copyWith(
      attendanceThreshold: const Value(70.0),
    );
    final withOverride = AttendanceRepository.computeStats(
      subjects: [customSubject],
      records: records,
      defaultThreshold: 80.0,
    );
    expect(withOverride.bySubject.single.effectiveThreshold, 70.0);
    expect(withOverride.bySubject.single.meetsThreshold, isTrue);
  });
}
