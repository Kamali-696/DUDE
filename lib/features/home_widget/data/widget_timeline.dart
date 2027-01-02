import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../schedule/data/schedule_repository.dart';
import '../../today/providers/today_providers.dart';

/// Which otter the widget shows. Names match `DudeWidget.kt`.
enum WidgetOtter { ready, excited, relaxed }

/// What the widget shows from [from] until the next entry begins.
class WidgetEntry {
  const WidgetEntry({
    required this.from,
    required this.label,
    required this.title,
    this.detail = '',
    this.then = '',
    this.tasks = '',
    this.otter = WidgetOtter.ready,
  });

  final DateTime from;
  final String label;
  final String title;
  final String detail;
  final String then;
  final String tasks;
  final WidgetOtter otter;

  Map<String, Object> toJson() => {
    'from': from.millisecondsSinceEpoch,
    'label': label,
    'title': title,
    'detail': detail,
    'then': then,
    'tasks': tasks,
    'otter': otter.name,
  };
}

/// Works out the widget's contents ahead of time, so Android can move from one
/// class to the next without starting the app.
abstract final class WidgetTimeline {
  static List<WidgetEntry> build({
    required List<DayPlan> days,
    required Map<int, Subject> subjects,
    required List<Task> tasks,
    required bool hasTimetable,
  }) {
    String name(EffectiveClassSession s) =>
        subjects[s.subjectId]?.name ?? 'Class';
    String time(int minutes) => ScheduleRepository.formatMinutes(minutes);
    DateTime at(DateTime day, int minutes) =>
        DateTime(day.year, day.month, day.day, 0, minutes);

    final entries = <WidgetEntry>[];
    for (final (index, day) in days.indexed) {
      final due = filterAndSortTodayTasks(tasks, day.date).length;
      final dueText = switch (due) {
        0 => 'No tasks due',
        1 => '1 task due',
        _ => '$due tasks due',
      };
      final sessions = day.sessions;

      if (sessions.isEmpty) {
        entries.add(
          WidgetEntry(
            from: at(day.date, 0),
            label: 'TODAY',
            title: day.holiday != null
                ? 'Holiday, no classes'
                : hasTimetable
                ? 'No classes today'
                : 'Add your classes',
            detail: day.holiday != null
                ? day.holiday!
                : hasTimetable
                ? 'The day is yours.'
                : 'Your next class will show up here.',
            tasks: dueText,
            otter: hasTimetable || day.holiday != null
                ? WidgetOtter.relaxed
                : WidgetOtter.ready,
          ),
        );
        continue;
      }

      var free = 0; // Minute from which nothing is running.
      for (final (i, s) in sessions.indexed) {
        final next = i + 1 < sessions.length ? sessions[i + 1] : null;
        final then = next == null
            ? 'Last class of the day'
            : 'Then ${name(next)} at ${time(next.startTimeMinutes)}';
        final lab = s.isLab ? ' · Lab' : '';
        if (s.startTimeMinutes > free || i == 0) {
          entries.add(
            WidgetEntry(
              from: at(day.date, free),
              label: 'NEXT CLASS',
              title: name(s),
              detail:
                  '${time(s.startTimeMinutes)} – '
                  '${time(s.endTimeMinutes)}$lab',
              then: then,
              tasks: dueText,
            ),
          );
        }
        entries.add(
          WidgetEntry(
            from: at(day.date, s.startTimeMinutes),
            label: 'NOW',
            title: name(s),
            detail: 'Until ${time(s.endTimeMinutes)}$lab',
            then: then,
            tasks: dueText,
          ),
        );
        free = s.endTimeMinutes;
      }

      final tomorrow = index + 1 < days.length
          ? days[index + 1].sessions.firstOrNull
          : null;
      entries.add(
        WidgetEntry(
          from: at(day.date, free),
          label: 'TODAY',
          title: 'All done for today',
          detail: tomorrow == null
              ? 'Nothing else on the timetable.'
              : 'Tomorrow: ${name(tomorrow)} at '
                    '${time(tomorrow.startTimeMinutes)}',
          tasks: dueText,
          otter: WidgetOtter.excited,
        ),
      );
    }

    if (days.isNotEmpty) {
      final last = days.last.date;
      entries.add(
        WidgetEntry(
          from: DateTime(last.year, last.month, last.day + 1),
          label: 'DUDE',
          title: 'Open me to catch up',
          detail: 'I need a fresh look at your timetable.',
        ),
      );
    }
    return entries;
  }

  static String encode(List<WidgetEntry> entries, {double? attendance}) =>
      jsonEncode({
        'attendance': attendance == null
            ? 'Attendance'
            : '${attendance.toStringAsFixed(0)}% attendance',
        'entries': [for (final e in entries) e.toJson()],
      });
}
