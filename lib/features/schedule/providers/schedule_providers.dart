import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/holidays.dart';
import '../data/schedule_repository.dart';

/// Repository provider backed by the shared [appDatabaseProvider].
final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) {
  return ScheduleRepository(ref.watch(appDatabaseProvider));
});

final holidaysRepositoryProvider = Provider<HolidaysRepository>((ref) {
  return HolidaysRepository(ref.watch(appDatabaseProvider));
});

/// Weekly days off and dated holidays.
final holidaysProvider = StreamProvider<HolidayCalendar>((ref) {
  return ref.watch(holidaysRepositoryProvider).watch();
});

/// Selected weekday (`1` = Monday .. `7` = Sunday) for the weekly timetable.
class SelectedWeekdayNotifier extends Notifier<int> {
  @override
  int build() => DateTime.now().weekday;

  void select(int weekday) {
    if (weekday >= 1 && weekday <= 7) {
      state = weekday;
    }
  }
}

final selectedWeekdayProvider = NotifierProvider<SelectedWeekdayNotifier, int>(
  SelectedWeekdayNotifier.new,
);

/// Selected calendar date for viewing/recording one-off timetable exceptions.
class SelectedExceptionDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void select(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }
}

final selectedExceptionDateProvider =
    NotifierProvider<SelectedExceptionDateNotifier, DateTime>(
      SelectedExceptionDateNotifier.new,
    );

/// Active (non-archived) subjects stream.
final activeSubjectsProvider = StreamProvider<List<Subject>>((ref) {
  return ref
      .watch(scheduleRepositoryProvider)
      .watchSubjects(includeArchived: false);
});

/// All subjects stream including archived ones (used for Subject management
/// and resolving historical timetable/exception labels).
final allSubjectsProvider = StreamProvider<List<Subject>>((ref) {
  return ref
      .watch(scheduleRepositoryProvider)
      .watchSubjects(includeArchived: true);
});

/// Active recurring timetable entries for the currently selected weekday,
/// ordered by start time.
final dayTimetableProvider = StreamProvider<List<TimetableEntry>>((ref) {
  final day = ref.watch(selectedWeekdayProvider);
  return ref.watch(scheduleRepositoryProvider).watchEntriesForDay(day);
});

/// All active recurring timetable entries across the week.
final allTimetableEntriesProvider = StreamProvider<List<TimetableEntry>>((ref) {
  return ref.watch(scheduleRepositoryProvider).watchAllActiveEntries();
});

/// One-off exceptions for the currently selected date.
final dateExceptionsProvider = StreamProvider<List<TimetableException>>((ref) {
  final date = ref.watch(selectedExceptionDateProvider);
  final isoDate = ScheduleRepository.toIsoDate(date);
  return ref.watch(scheduleRepositoryProvider).watchExceptionsForDate(isoDate);
});
