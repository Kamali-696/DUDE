import 'dart:convert';

import '../../../core/database/app_database.dart';

/// A named break covering one day or several in a row.
class Holiday {
  Holiday({required this.name, required DateTime start, required DateTime end})
    : start = DateTime(start.year, start.month, start.day),
      end = DateTime(end.year, end.month, end.day);

  factory Holiday.fromJson(Map<String, dynamic> json) => Holiday(
    name: json['name'] as String,
    start: DateTime.parse(json['start'] as String),
    end: DateTime.parse(json['end'] as String),
  );

  final String name;
  final DateTime start;
  final DateTime end;

  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  bool isSameAs(Holiday other) =>
      name == other.name && start == other.start && end == other.end;

  Map<String, dynamic> toJson() => {
    'name': name,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
  };
}

/// Days without classes: some weekdays every week, plus named breaks.
class HolidayCalendar {
  const HolidayCalendar({this.weekdays = const {}, this.breaks = const []});

  factory HolidayCalendar.decode(String? raw) {
    if (raw == null || raw.isEmpty) return const HolidayCalendar();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return HolidayCalendar(
        weekdays: {for (final d in json['weekdays'] as List) d as int},
        breaks: [
          for (final b in json['breaks'] as List)
            Holiday.fromJson(b as Map<String, dynamic>),
        ],
      );
    } on Object {
      // Unreadable data must never hide the timetable.
      return const HolidayCalendar();
    }
  }

  /// Weekly days off, as `DateTime.weekday` numbers.
  final Set<int> weekdays;

  /// Ordered by start date.
  final List<Holiday> breaks;

  /// Why [date] is a holiday, or null when classes run as usual.
  String? nameFor(DateTime date) {
    for (final b in breaks) {
      if (b.contains(date)) return b.name;
    }
    return weekdays.contains(date.weekday) ? 'Weekly day off' : null;
  }

  bool isHoliday(DateTime date) => nameFor(date) != null;

  String encode() => jsonEncode({
    'weekdays': [...weekdays]..sort(),
    'breaks': [for (final b in breaks) b.toJson()],
  });
}

/// Keeps the [HolidayCalendar] under one key in the `Settings` table, so
/// backups include it and no schema change is needed.
class HolidaysRepository {
  HolidaysRepository(this._db);

  static const storageKey = 'holidays_json';

  final AppDatabase _db;

  Stream<HolidayCalendar> watch() =>
      _db.settingsDao.watchValue(storageKey).map(HolidayCalendar.decode);

  Future<HolidayCalendar> load() async =>
      HolidayCalendar.decode(await _db.settingsDao.getValue(storageKey));

  Future<void> setWeekday(int weekday, {required bool isOff}) => _change(
    (c) => HolidayCalendar(
      weekdays: isOff
          ? {...c.weekdays, weekday}
          : ({...c.weekdays}..remove(weekday)),
      breaks: c.breaks,
    ),
  );

  /// Adds [holiday], taking the place of [replacing] when editing.
  Future<void> saveBreak(Holiday holiday, {Holiday? replacing}) => _change(
    (c) => HolidayCalendar(
      weekdays: c.weekdays,
      breaks: [
        for (final b in c.breaks)
          if (replacing == null || !b.isSameAs(replacing)) b,
        holiday,
      ]..sort((a, b) => a.start.compareTo(b.start)),
    ),
  );

  Future<void> deleteBreak(Holiday holiday) => _change(
    (c) => HolidayCalendar(
      weekdays: c.weekdays,
      breaks: [
        for (final b in c.breaks)
          if (!b.isSameAs(holiday)) b,
      ],
    ),
  );

  /// A transaction, so two quick taps can't overwrite each other.
  Future<void> _change(HolidayCalendar Function(HolidayCalendar) update) =>
      _db.transaction(
        () async =>
            _db.settingsDao.setValue(storageKey, update(await load()).encode()),
      );
}
