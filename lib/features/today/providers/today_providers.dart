import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_constants.dart';
import '../../attendance/providers/attendance_providers.dart';
import '../../schedule/data/schedule_repository.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../../tasks/providers/tasks_providers.dart';

/// Current local calendar day used by the Today dashboard (override in tests).
final todayDateProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Recurring entries for today's weekday.
final todayRecurringProvider = StreamProvider<List<TimetableEntry>>((ref) {
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(scheduleRepositoryProvider)
      .watchEntriesForDay(today.weekday);
});

/// Date-specific timetable exceptions for today.
final todayExceptionsProvider = StreamProvider<List<TimetableException>>((ref) {
  final today = ref.watch(todayDateProvider);
  final isoDate = ScheduleRepository.toIsoDate(today);
  return ref.watch(scheduleRepositoryProvider).watchExceptionsForDate(isoDate);
});

/// Attendance records marked for today.
final todayAttendanceRecordsProvider = StreamProvider<List<AttendanceRecord>>((
  ref,
) {
  final today = ref.watch(todayDateProvider);
  final isoDate = ScheduleRepository.toIsoDate(today);
  return ref.watch(attendanceRepositoryProvider).watchRecordsForDate(isoDate);
});

/// Effective class schedule for today (including substitutes, extras,
/// reschedules, and excluding cancelled classes).
final todayEffectiveScheduleProvider =
    Provider<AsyncValue<List<EffectiveClassSession>>>((ref) {
      final recurringAsync = ref.watch(todayRecurringProvider);
      final exceptionsAsync = ref.watch(todayExceptionsProvider);
      final holidays = ref.watch(holidaysProvider).asData?.value;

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
          holidays == null) {
        return const AsyncValue.loading();
      }

      return AsyncValue.data(
        ScheduleRepository.buildEffectiveSchedule(
          recurring: holidays.isHoliday(ref.watch(todayDateProvider))
              ? const []
              : recurringAsync.requireValue,
          exceptions: exceptionsAsync.requireValue,
        ),
      );
    });

/// The classes taking place on one date.
class DayPlan {
  const DayPlan({required this.date, required this.sessions, this.holiday});

  final DateTime date;
  final List<EffectiveClassSession> sessions;

  /// The holiday's name, or null on a normal day.
  final String? holiday;
}

final _upcomingExceptionsProvider = StreamProvider<List<TimetableException>>((
  ref,
) {
  final today = ref.watch(todayDateProvider);
  return ref
      .watch(scheduleRepositoryProvider)
      .watchExceptionsFrom(ScheduleRepository.toIsoDate(today));
});

/// Effective classes for today and the next 13 days, so the widget and the
/// morning briefing stay right on days the app isn't opened.
final upcomingDaysProvider = Provider<AsyncValue<List<DayPlan>>>((ref) {
  final today = ref.watch(todayDateProvider);
  final entries = ref.watch(allTimetableEntriesProvider).asData?.value;
  final exceptions = ref.watch(_upcomingExceptionsProvider).asData?.value;
  final holidays = ref.watch(holidaysProvider).asData?.value;
  if (entries == null || exceptions == null || holidays == null) {
    return const AsyncValue.loading();
  }

  return AsyncValue.data([
    for (var i = 0; i < 14; i++)
      () {
        final date = DateTime(today.year, today.month, today.day + i);
        final isoDate = ScheduleRepository.toIsoDate(date);
        final holiday = holidays.nameFor(date);
        return DayPlan(
          date: date,
          holiday: holiday,
          sessions: ScheduleRepository.buildEffectiveSchedule(
            recurring: [
              for (final e in entries)
                if (holiday == null && e.dayOfWeek == date.weekday) e,
            ],
            exceptions: [
              for (final e in exceptions)
                if (e.date == isoDate) e,
            ],
          ),
        );
      }(),
  ]);
});

int _priorityRank(String priority) {
  return switch (priority) {
    TaskPriority.high => 0,
    TaskPriority.medium => 1,
    TaskPriority.low => 2,
    _ => 3,
  };
}

/// Returns only pending tasks that are overdue or due on [today], sorted with
/// high-priority tasks first, then earliest deadline first.
List<Task> filterAndSortTodayTasks(List<Task> tasks, DateTime today) {
  final endOfToday = DateTime(today.year, today.month, today.day, 23, 59, 59);
  final filtered = tasks.where((task) {
    if (task.isCompleted || task.isArchived || task.deadline == null) {
      return false;
    }
    return !task.deadline!.isAfter(endOfToday);
  }).toList();

  filtered.sort((a, b) {
    final byPriority = _priorityRank(a.priority)
        .compareTo(_priorityRank(b.priority));
    if (byPriority != 0) return byPriority;
    return a.deadline!.compareTo(b.deadline!);
  });
  return filtered;
}

/// Live overdue + today-due pending tasks sorted with high priority first.
final todayPriorityTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final today = ref.watch(todayDateProvider);
  final tasksAsync = ref.watch(allTasksProvider);
  return tasksAsync.whenData((tasks) => filterAndSortTodayTasks(tasks, today));
});
