/// Temporary in-memory sample data for the Today dashboard (Phase 2 only).
///
/// This file intentionally contains static UI preview data — no database,
/// repository, or network code exists yet. It will be replaced when real
/// feature persistence is introduced in later phases.
abstract final class TodaySampleData {
  static const String motivationalQuote =
      'Small calm steps today turn big goals into easy wins.';

  static const String motivationalAuthor = 'Dude daily nudge';

  static const List<SampleScheduleItem> scheduleItems = [
    SampleScheduleItem(
      timeRange: '09:00 – 10:00',
      title: 'Data Structures & Algorithms',
      location: 'Room 204',
      accent: SamplePastelAccent.lavender,
    ),
    SampleScheduleItem(
      timeRange: '11:00 – 12:30',
      title: 'Mobile App Workshop',
      location: 'Lab B',
      accent: SamplePastelAccent.skyBlue,
    ),
    SampleScheduleItem(
      timeRange: '14:00 – 15:00',
      title: 'Project Sync',
      location: 'Library Pod 2',
      accent: SamplePastelAccent.mint,
    ),
  ];

  static const List<SampleAttendanceItem> attendanceItems = [
    SampleAttendanceItem(subject: 'Algorithms', percentage: 92),
    SampleAttendanceItem(subject: 'Operating Systems', percentage: 84),
    SampleAttendanceItem(subject: 'UI Engineering', percentage: 76),
  ];

  static const List<SampleTaskItem> taskItems = [
    SampleTaskItem(
      title: 'Review Flutter layout notes',
      dueLabel: 'Today · 5:00 PM',
      tag: 'Study',
      accent: SamplePastelAccent.peach,
    ),
    SampleTaskItem(
      title: 'Submit OS lab summary',
      dueLabel: 'Tomorrow · 11:59 PM',
      tag: 'Lab',
      accent: SamplePastelAccent.lavender,
    ),
    SampleTaskItem(
      title: 'Pick topics for group seminar',
      dueLabel: 'Fri · 2:00 PM',
      tag: 'Team',
      accent: SamplePastelAccent.mint,
    ),
  ];

  static const List<SampleNoteItem> noteItems = [
    SampleNoteItem(
      title: 'Quick study plan',
      preview: 'Start with tree traversals, then practice two medium problems.',
      updatedLabel: 'Updated 15m ago',
      accent: SamplePastelAccent.skyBlue,
    ),
    SampleNoteItem(
      title: 'App ideas to explore',
      preview: 'Voice quick-capture for tasks and gentle end-of-day check-in.',
      updatedLabel: 'Updated 2h ago',
      accent: SamplePastelAccent.peach,
    ),
  ];
}

enum SamplePastelAccent { lavender, mint, skyBlue, peach }

class SampleScheduleItem {
  const SampleScheduleItem({
    required this.timeRange,
    required this.title,
    required this.location,
    required this.accent,
  });

  final String timeRange;
  final String title;
  final String location;
  final SamplePastelAccent accent;
}

class SampleAttendanceItem {
  const SampleAttendanceItem({
    required this.subject,
    required this.percentage,
  });

  final String subject;
  final int percentage;
}

class SampleTaskItem {
  const SampleTaskItem({
    required this.title,
    required this.dueLabel,
    required this.tag,
    required this.accent,
  });

  final String title;
  final String dueLabel;
  final String tag;
  final SamplePastelAccent accent;
}

class SampleNoteItem {
  const SampleNoteItem({
    required this.title,
    required this.preview,
    required this.updatedLabel,
    required this.accent,
  });

  final String title;
  final String preview;
  final String updatedLabel;
  final SamplePastelAccent accent;
}
