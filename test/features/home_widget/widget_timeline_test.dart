import 'dart:convert';

import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/core/database/database_provider.dart';
import 'package:dude/core/platform/dude_platform.dart';
import 'package:dude/features/home_widget/data/widget_timeline.dart';
import 'package:dude/features/home_widget/providers/home_widget_providers.dart';
import 'package:dude/features/schedule/data/schedule_repository.dart';
import 'package:dude/features/today/providers/today_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingPlatform extends DudePlatform {
  final updates = <String>[];

  @override
  Future<void> updateWidget(String json) async => updates.add(json);
}

void main() {
  final monday = DateTime(2027, 1, 4);

  Subject subject(int id, String name) => Subject(
    id: id,
    name: name,
    code: null,
    attendanceThreshold: 75,
    isArchived: false,
  );

  EffectiveClassSession session(int subject, int start, int end) =>
      EffectiveClassSession(
        subjectId: subject,
        startTimeMinutes: start,
        endTimeMinutes: end,
        isLab: false,
        sourceType: 'regular',
      );

  final timeline = WidgetTimeline.build(
    days: [
      DayPlan(
        date: monday,
        sessions: [
          session(1, 540, 600),
          session(2, 600, 660), // straight after the first
          session(1, 780, 840),
        ],
      ),
      DayPlan(date: DateTime(2027, 1, 5), sessions: [session(2, 540, 600)]),
      DayPlan(date: DateTime(2027, 1, 6), sessions: const []),
    ],
    subjects: {1: subject(1, 'Maths'), 2: subject(2, 'Physics')},
    tasks: [
      Task(
        id: 1,
        title: 'Essay',
        description: '',
        deadline: DateTime(2027, 1, 5),
        priority: TaskPriority.high,
        isCompleted: false,
        createdAt: monday,
        isArchived: false,
      ),
    ],
    hasTimetable: true,
  );

  WidgetEntry at(int day, int hour, int minute) => timeline.lastWhere(
    (e) => !e.from.isAfter(DateTime(2027, 1, day, hour, minute)),
  );

  test('follows the day from class to class', () {
    expect(at(4, 7, 0).label, 'NEXT CLASS');
    expect(at(4, 7, 0).title, 'Maths');
    expect(at(4, 9, 30).label, 'NOW');
    expect(at(4, 9, 30).then, 'Then Physics at 10:00 AM');
    expect(at(4, 10, 0).title, 'Physics');
    expect(at(4, 10, 0).label, 'NOW');
    expect(at(4, 11, 30).label, 'NEXT CLASS');
    expect(at(4, 11, 30).title, 'Maths');
    expect(at(4, 13, 30).then, 'Last class of the day');
    expect(at(4, 20, 0).title, 'All done for today');
    expect(at(4, 20, 0).detail, 'Tomorrow: Physics at 9:00 AM');
    expect(at(6, 12, 0).title, 'No classes today');
    expect(at(7, 0, 0).title, 'Open me to catch up');
  });

  test('counts the tasks due on each day, and stays in time order', () {
    expect(at(4, 9, 0).tasks, 'No tasks due');
    expect(at(5, 9, 0).tasks, '1 task due');
    for (var i = 1; i < timeline.length; i++) {
      expect(timeline[i].from.isAfter(timeline[i - 1].from), isTrue);
    }
  });

  test('sends new contents when the timetable changes', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final platform = _RecordingPlatform();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        dudePlatformProvider.overrideWithValue(platform),
        todayDateProvider.overrideWithValue(monday),
      ],
    );
    addTearDown(db.close);
    addTearDown(container.dispose);
    container.listen(homeWidgetSyncProvider, (_, _) {});

    /// Waits for an update whose first entry is titled [title].
    Future<List<dynamic>> entriesTitled(String title) async {
      for (var i = 0; i < 100; i++) {
        if (platform.updates.isNotEmpty) {
          final entries = jsonDecode(platform.updates.last)['entries'] as List;
          if (entries.first['title'] == title) return entries;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      fail('No update titled "$title"; got ${platform.updates.length}');
    }

    await entriesTitled('Add your classes');

    final schedule = ScheduleRepository(db);
    final id = await schedule.createSubject(name: 'Biology');
    await schedule.createTimetableEntry(
      dayOfWeek: DateTime.monday,
      subjectId: id,
      startTimeMinutes: 540,
      endTimeMinutes: 600,
      isLab: false,
    );
    final entries = await entriesTitled('Biology');
    // The same class a week later is planned too.
    expect(entries.where((e) => e['label'] == 'NOW').map((e) => e['from']), [
      DateTime(2027, 1, 4, 9).millisecondsSinceEpoch,
      DateTime(2027, 1, 11, 9).millisecondsSinceEpoch,
    ]);
  });

  test('a holiday says so', () {
    final entry = WidgetTimeline.build(
      days: [DayPlan(date: monday, sessions: const [], holiday: 'Diwali')],
      subjects: const {},
      tasks: const [],
      hasTimetable: true,
    ).first;
    expect(entry.title, 'Holiday, no classes');
    expect(entry.detail, 'Diwali');
  });
}
