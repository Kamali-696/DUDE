import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../schedule/data/schedule_repository.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../data/attendance_repository.dart';

/// Repository provider backed by the shared [appDatabaseProvider].
final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(ref.watch(appDatabaseProvider));
});

/// Selected date for viewing and marking daily attendance.
class SelectedAttendanceDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void select(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }
}

final selectedAttendanceDateProvider =
    NotifierProvider<SelectedAttendanceDateNotifier, DateTime>(
      SelectedAttendanceDateNotifier.new,
    );

/// All historical attendance records stream.
final allAttendanceRecordsProvider = StreamProvider<List<AttendanceRecord>>((
  ref,
) {
  return ref.watch(attendanceRepositoryProvider).watchAllRecords();
});

/// Attendance records for the currently selected date.
final dateAttendanceRecordsProvider = StreamProvider<List<AttendanceRecord>>((
  ref,
) {
  final date = ref.watch(selectedAttendanceDateProvider);
  final isoDate = ScheduleRepository.toIsoDate(date);
  return ref.watch(attendanceRepositoryProvider).watchRecordsForDate(isoDate);
});

/// Exceptions for the currently selected attendance date.
final attendanceDateExceptionsProvider =
    StreamProvider<List<TimetableException>>((ref) {
      final date = ref.watch(selectedAttendanceDateProvider);
      final isoDate = ScheduleRepository.toIsoDate(date);
      return ref
          .watch(scheduleRepositoryProvider)
          .watchExceptionsForDate(isoDate);
    });

/// Recurring entries for the selected attendance date's weekday.
final attendanceDayRecurringProvider = StreamProvider<List<TimetableEntry>>((
  ref,
) {
  final date = ref.watch(selectedAttendanceDateProvider);
  return ref.watch(scheduleRepositoryProvider).watchEntriesForDay(date.weekday);
});

/// Effective schedule for the selected attendance date (reusing Phase 4 logic).
final attendanceEffectiveScheduleProvider =
    Provider<AsyncValue<List<EffectiveClassSession>>>((ref) {
      final recurringAsync = ref.watch(attendanceDayRecurringProvider);
      final exceptionsAsync = ref.watch(attendanceDateExceptionsProvider);
      final recordsAsync = ref.watch(dateAttendanceRecordsProvider);
      final holidays = ref.watch(holidaysProvider).asData?.value;
      final date = ref.watch(selectedAttendanceDateProvider);

      if (recurringAsync.hasError) {
        return AsyncValue.error(
          recurringAsync.error!,
          recurringAsync.stackTrace!,
        );
      }
      if (exceptionsAsync.hasError) {
        return AsyncValue.error(
          exceptionsAsync.error!,
          exceptionsAsync.stackTrace!,
        );
      }
      if (!recurringAsync.hasValue ||
          !exceptionsAsync.hasValue ||
          !recordsAsync.hasValue ||
          holidays == null) {
        return const AsyncValue.loading();
      }

      // On a holiday, keep only classes that were already marked: those still
      // count, so they must stay visible and editable.
      final marked = {
        for (final r in recordsAsync.requireValue) r.timetableEntryId,
      };
      final isHoliday = holidays.isHoliday(date);

      return AsyncValue.data(
        ScheduleRepository.buildEffectiveSchedule(
          recurring: [
            for (final e in recurringAsync.requireValue)
              if (!isHoliday || marked.contains(e.id)) e,
          ],
          exceptions: exceptionsAsync.requireValue,
        ),
      );
    });

/// Combined overall and per-subject attendance statistics.
final overallAttendanceStatsProvider =
    Provider<AsyncValue<OverallAttendanceStats>>((ref) {
      final subjectsAsync = ref.watch(allSubjectsProvider);
      final recordsAsync = ref.watch(allAttendanceRecordsProvider);
      final defaultThreshold = ref.watch(minAttendanceThresholdProvider);

      if (subjectsAsync.hasError) {
        return AsyncValue.error(
          subjectsAsync.error!,
          subjectsAsync.stackTrace!,
        );
      }
      if (recordsAsync.hasError) {
        return AsyncValue.error(recordsAsync.error!, recordsAsync.stackTrace!);
      }
      if (!subjectsAsync.hasValue || !recordsAsync.hasValue) {
        return const AsyncValue.loading();
      }

      return AsyncValue.data(
        AttendanceRepository.computeStats(
          subjects: subjectsAsync.requireValue,
          records: recordsAsync.requireValue,
          defaultThreshold: defaultThreshold,
        ),
      );
    });
