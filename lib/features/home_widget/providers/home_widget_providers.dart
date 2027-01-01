import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/dude_platform.dart';
import '../../attendance/providers/attendance_providers.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../../tasks/providers/tasks_providers.dart';
import '../../today/providers/today_providers.dart';
import '../data/widget_timeline.dart';

/// Refreshes the home screen widget whenever the data it shows changes.
final homeWidgetSyncProvider = Provider<void>((ref) {
  final days = ref.watch(upcomingDaysProvider).asData?.value;
  final entries = ref.watch(allTimetableEntriesProvider).asData?.value;
  final subjects = ref.watch(allSubjectsProvider).asData?.value;
  final tasks = ref.watch(allTasksProvider).asData?.value;
  final stats = ref.watch(overallAttendanceStatsProvider).asData?.value;
  if (days == null ||
      entries == null ||
      subjects == null ||
      tasks == null ||
      stats == null) {
    return;
  }

  final timeline = WidgetTimeline.build(
    days: days,
    subjects: {for (final s in subjects) s.id: s},
    tasks: tasks,
    hasTimetable:
        entries.isNotEmpty || days.any((day) => day.sessions.isNotEmpty),
  );
  ref
      .watch(dudePlatformProvider)
      .updateWidget(
        WidgetTimeline.encode(timeline, attendance: stats.overall.percentage),
      );
});
