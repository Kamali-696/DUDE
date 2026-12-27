import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/features/attendance/data/attendance_repository.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ScheduleRepository scheduleRepo;
  late AttendanceRepository attendanceRepo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    scheduleRepo = ScheduleRepository(db);
    attendanceRepo = AttendanceRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('marks and updates Present, Absent, and Cancelled per session', () async {
    final subjectId = await scheduleRepo.createSubject(name: 'Algorithms');
    final date = DateTime(2026, 12, 28); // Monday (1)
    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1,
      subjectId: subjectId,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
    );

    final session = (await scheduleRepo.getEffectiveScheduleForDate(date)).single;

    // Mark Present
    final id1 = await attendanceRepo.markAttendance(
      date: date,
      session: session,
      status: AttendanceStatus.present,
    );
    expect(
      (await db.attendanceDao.getRecordById(id1))!.status,
      AttendanceStatus.present,
    );

    // Update same slot to Absent (no duplicate row created)
    final id2 = await attendanceRepo.markAttendance(
      date: date,
      session: session,
      status: AttendanceStatus.absent,
    );
    expect(id2, id1);
    expect(
      (await db.attendanceDao.getRecordById(id1))!.status,
      AttendanceStatus.absent,
    );

    // Update to Cancelled
    await attendanceRepo.markAttendance(
      date: date,
      session: session,
      status: AttendanceStatus.cancelled,
    );
    expect(await db.attendanceDao.getRecordsForDate('2026-12-28'), hasLength(1));
    expect(
      (await db.attendanceDao.getRecordById(id1))!.status,
      AttendanceStatus.cancelled,
    );
  });

  test('rejects invalid attendance status', () async {
    final subjectId = await scheduleRepo.createSubject(name: 'Math');
    final date = DateTime(2026, 12, 28);
    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1,
      subjectId: subjectId,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
    );
    final session = (await scheduleRepo.getEffectiveScheduleForDate(date)).single;

    await expectLater(
      () => attendanceRepo.markAttendance(
        date: date,
        session: session,
        status: 'excused',
      ),
      throwsA(isA<AttendanceValidationException>()),
    );
  });

  test('computes subject-wise and overall percentages excluding cancelled '
      'and pending, counting each lab as 1 unit', () async {
    final theoryId = await scheduleRepo.createSubject(name: 'DBMS');
    final labId = await scheduleRepo.createSubject(
      name: 'DBMS Lab',
      attendanceThreshold: 75.0,
    );
    final date1 = DateTime(2026, 12, 28); // Monday (1)
    final date2 = DateTime(2026, 12, 29); // Tuesday (2)

    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1,
      subjectId: theoryId,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
    );
    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1,
      subjectId: labId,
      startTimeMinutes: 14 * 60,
      endTimeMinutes: 16 * 60,
      isLab: true,
    );
    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 2,
      subjectId: theoryId,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
    );

    final monSessions = await scheduleRepo.getEffectiveScheduleForDate(date1);
    final tueSessions = await scheduleRepo.getEffectiveScheduleForDate(date2);

    // DBMS: 1 present, 1 absent -> 50% (below 75% threshold)
    await attendanceRepo.markAttendance(
      date: date1,
      session: monSessions.first,
      status: AttendanceStatus.present,
    );
    await attendanceRepo.markAttendance(
      date: date2,
      session: tueSessions.single,
      status: AttendanceStatus.absent,
    );
    // DBMS Lab (2h): 1 present -> counts as 1 unit -> 100%
    await attendanceRepo.markAttendance(
      date: date1,
      session: monSessions.last,
      status: AttendanceStatus.present,
    );

    // Cancelled extra class must NOT affect denominator
    await scheduleRepo.createException(
      date: date2,
      exceptionType: TimetableExceptionType.extra,
      subjectId: labId,
      startTimeMinutes: 11 * 60,
      endTimeMinutes: 12 * 60,
    );
    final tueUpdated = await scheduleRepo.getEffectiveScheduleForDate(date2);
    await attendanceRepo.markAttendance(
      date: date2,
      session: tueUpdated.last,
      status: AttendanceStatus.cancelled,
    );

    final subjects = await scheduleRepo.getSubjects(includeArchived: true);
    final records = await attendanceRepo.watchAllRecords().first;
    final stats = AttendanceRepository.computeStats(
      subjects: subjects,
      records: records,
    );

    // Overall: 2 present, 1 absent, 1 cancelled -> 2/3 = 66.67%
    expect(stats.overall.present, 2);
    expect(stats.overall.absent, 1);
    expect(stats.overall.cancelled, 1);
    expect(stats.overall.conducted, 3);
    expect(stats.overall.percentage, closeTo(66.67, 0.05));

    final theoryStats = stats.bySubject.firstWhere(
      (s) => s.subject.id == theoryId,
    );
    final labStats = stats.bySubject.firstWhere((s) => s.subject.id == labId);

    expect(theoryStats.percentage, 50.0);
    expect(theoryStats.meetsThreshold, isFalse);
    expect(labStats.summary.conducted, 1);
    expect(labStats.percentage, 100.0);
    expect(labStats.meetsThreshold, isTrue);
  });

  test('credits substitute class to actual subject taught', () async {
    final mathId = await scheduleRepo.createSubject(name: 'Math');
    final physicsId = await scheduleRepo.createSubject(name: 'Physics');
    final date = DateTime(2026, 12, 28); // Monday (1)

    final slotId = await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1,
      subjectId: mathId,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
    );
    await scheduleRepo.createException(
      date: date,
      exceptionType: TimetableExceptionType.substitute,
      timetableEntryId: slotId,
      subjectId: physicsId,
    );

    final effective = await scheduleRepo.getEffectiveScheduleForDate(date);
    expect(effective, hasLength(1));
    expect(effective.single.subjectId, physicsId);

    await attendanceRepo.markAttendance(
      date: date,
      session: effective.single,
      status: AttendanceStatus.present,
    );

    final subjects = await scheduleRepo.getSubjects();
    final records = await attendanceRepo.watchAllRecords().first;
    final stats = AttendanceRepository.computeStats(
      subjects: subjects,
      records: records,
    );

    final mathStats = stats.bySubject.firstWhere((s) => s.subject.id == mathId);
    final physicsStats = stats.bySubject.firstWhere(
      (s) => s.subject.id == physicsId,
    );

    expect(mathStats.summary.conducted, 0);
    expect(mathStats.percentage, isNull);
    expect(physicsStats.summary.present, 1);
    expect(physicsStats.percentage, 100.0);
  });

  test('keeps separate records for the same recurring slot on different Mondays',
      () async {
    final subjectId = await scheduleRepo.createSubject(name: 'Compilers');
    await scheduleRepo.createTimetableEntry(
      dayOfWeek: 1, // Monday
      subjectId: subjectId,
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
    );

    final monday1 = DateTime(2026, 12, 28);
    final monday2 = DateTime(2027, 1, 4);
    final session1 =
        (await scheduleRepo.getEffectiveScheduleForDate(monday1)).single;
    final session2 =
        (await scheduleRepo.getEffectiveScheduleForDate(monday2)).single;

    expect(session1.timetableEntryId, session2.timetableEntryId);

    final id1 = await attendanceRepo.markAttendance(
      date: monday1,
      session: session1,
      status: AttendanceStatus.present,
    );
    final id2 = await attendanceRepo.markAttendance(
      date: monday2,
      session: session2,
      status: AttendanceStatus.absent,
    );

    expect(id2, isNot(id1));
    expect(
      (await db.attendanceDao.getRecordById(id1))!.status,
      AttendanceStatus.present,
    );
    expect(
      (await db.attendanceDao.getRecordById(id2))!.status,
      AttendanceStatus.absent,
    );

    // Even when passed multi-date records, lookup matches date AND slot ID.
    final allRecords = await attendanceRepo.watchAllRecords().first;
    expect(allRecords, hasLength(2));
    expect(
      AttendanceRepository.findRecordForSession(
        allRecords,
        session1,
        isoDate: '2026-12-28',
      )?.id,
      id1,
    );
    expect(
      AttendanceRepository.findRecordForSession(
        allRecords,
        session2,
        isoDate: '2027-01-04',
      )?.id,
      id2,
    );
    expect(
      AttendanceRepository.findRecordForSession(
        allRecords,
        session1,
        isoDate: '2027-01-11',
      ),
      isNull,
    );

    final stats = AttendanceRepository.computeStats(
      subjects: await scheduleRepo.getSubjects(),
      records: allRecords,
    );
    expect(stats.overall.present, 1);
    expect(stats.overall.absent, 1);
    expect(stats.overall.conducted, 2);
    expect(stats.overall.percentage, 50.0);
  });
}
