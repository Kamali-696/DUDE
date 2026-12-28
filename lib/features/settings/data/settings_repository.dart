import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../../core/database/app_database.dart';

/// Keys stored in the Drift `Settings` key-value table.
abstract final class SettingsKeys {
  static const String themeMode = 'theme_mode';
  static const String minAttendanceThreshold = 'min_attendance_threshold';
  static const String morningBriefingHour = 'morning_briefing_hour';
  static const String morningBriefingMinute = 'morning_briefing_minute';
  static const String notificationsEnabled = 'notifications_enabled';
  static const String morningBriefingEnabled = 'morning_briefing_enabled';
  static const String briefingIncludeSchedule = 'briefing_include_schedule';
  static const String briefingIncludeTasks = 'briefing_include_tasks';
  static const String briefingIncludeAttendance = 'briefing_include_attendance';
  static const String briefingIncludeMotivation = 'briefing_include_motivation';
}

/// Validation error thrown by [SettingsRepository].
class SettingsValidationException implements Exception {
  const SettingsValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Strongly typed local app preferences for Settings & Morning Briefing.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.minAttendanceThreshold = 75.0,
    this.morningBriefingHour = 7,
    this.morningBriefingMinute = 0,
    this.notificationsEnabled = true,
    this.morningBriefingEnabled = true,
    this.briefingIncludeSchedule = true,
    this.briefingIncludeTasks = true,
    this.briefingIncludeAttendance = true,
    this.briefingIncludeMotivation = true,
  });

  /// Light, dark, or following the phone.
  final ThemeMode themeMode;
  final double minAttendanceThreshold;
  final int morningBriefingHour;
  final int morningBriefingMinute;
  final bool notificationsEnabled;
  final bool morningBriefingEnabled;
  final bool briefingIncludeSchedule;
  final bool briefingIncludeTasks;
  final bool briefingIncludeAttendance;
  final bool briefingIncludeMotivation;

  int get morningBriefingMinutes =>
      morningBriefingHour * 60 + morningBriefingMinute;

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? minAttendanceThreshold,
    int? morningBriefingHour,
    int? morningBriefingMinute,
    bool? notificationsEnabled,
    bool? morningBriefingEnabled,
    bool? briefingIncludeSchedule,
    bool? briefingIncludeTasks,
    bool? briefingIncludeAttendance,
    bool? briefingIncludeMotivation,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      minAttendanceThreshold:
          minAttendanceThreshold ?? this.minAttendanceThreshold,
      morningBriefingHour: morningBriefingHour ?? this.morningBriefingHour,
      morningBriefingMinute:
          morningBriefingMinute ?? this.morningBriefingMinute,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      morningBriefingEnabled:
          morningBriefingEnabled ?? this.morningBriefingEnabled,
      briefingIncludeSchedule:
          briefingIncludeSchedule ?? this.briefingIncludeSchedule,
      briefingIncludeTasks: briefingIncludeTasks ?? this.briefingIncludeTasks,
      briefingIncludeAttendance:
          briefingIncludeAttendance ?? this.briefingIncludeAttendance,
      briefingIncludeMotivation:
          briefingIncludeMotivation ?? this.briefingIncludeMotivation,
    );
  }
}

/// Persists and validates [AppSettings] using the existing Drift [SettingsDao].
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<AppSettings> load() async {
    final rows = await _db.settingsDao.getAllSettings();
    final map = {for (final r in rows) r.key: r.value};

    double parseDouble(String key, double fallback) {
      final raw = map[key];
      if (raw == null) return fallback;
      final parsed = double.tryParse(raw);
      if (parsed == null || parsed < 0 || parsed > 100) return fallback;
      return parsed;
    }

    int parseInt(
      String key,
      int fallback, {
      required int min,
      required int max,
    }) {
      final raw = map[key];
      if (raw == null) return fallback;
      final parsed = int.tryParse(raw);
      if (parsed == null || parsed < min || parsed > max) return fallback;
      return parsed;
    }

    bool parseBool(String key, bool fallback) {
      final raw = map[key];
      if (raw == null) return fallback;
      return raw == 'true';
    }

    return AppSettings(
      themeMode:
          ThemeMode.values.asNameMap()[map[SettingsKeys.themeMode]] ??
          ThemeMode.system,
      minAttendanceThreshold: parseDouble(
        SettingsKeys.minAttendanceThreshold,
        75.0,
      ),
      morningBriefingHour: parseInt(
        SettingsKeys.morningBriefingHour,
        7,
        min: 0,
        max: 23,
      ),
      morningBriefingMinute: parseInt(
        SettingsKeys.morningBriefingMinute,
        0,
        min: 0,
        max: 59,
      ),
      notificationsEnabled: parseBool(SettingsKeys.notificationsEnabled, true),
      morningBriefingEnabled: parseBool(
        SettingsKeys.morningBriefingEnabled,
        true,
      ),
      briefingIncludeSchedule: parseBool(
        SettingsKeys.briefingIncludeSchedule,
        true,
      ),
      briefingIncludeTasks: parseBool(SettingsKeys.briefingIncludeTasks, true),
      briefingIncludeAttendance: parseBool(
        SettingsKeys.briefingIncludeAttendance,
        true,
      ),
      briefingIncludeMotivation: parseBool(
        SettingsKeys.briefingIncludeMotivation,
        true,
      ),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _db.settingsDao.setValue(SettingsKeys.themeMode, mode.name);

  Future<void> setMinAttendanceThreshold(double value) async {
    if (value < 0 || value > 100) {
      throw const SettingsValidationException(
        'Minimum attendance must be between 0% and 100%.',
      );
    }
    await _db.settingsDao.setValue(
      SettingsKeys.minAttendanceThreshold,
      value.toString(),
    );
  }

  Future<void> setMorningBriefingTime({
    required int hour,
    required int minute,
  }) async {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw const SettingsValidationException('Invalid briefing time.');
    }
    await _db.settingsDao.setValue(
      SettingsKeys.morningBriefingHour,
      hour.toString(),
    );
    await _db.settingsDao.setValue(
      SettingsKeys.morningBriefingMinute,
      minute.toString(),
    );
  }

  Future<void> setBool(String key, bool value) {
    return _db.settingsDao.setValue(key, value ? 'true' : 'false');
  }
}
