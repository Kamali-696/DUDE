import 'dart:convert';

import '../../../core/database/app_database.dart';

/// Customizable local personal reminder stored in the existing `Settings` table.
class PersonalReminder {
  const PersonalReminder({
    required this.id,
    required this.title,
    required this.hour,
    required this.minute,
    this.enabled = true,
  });

  final int id;
  final String title;
  final int hour;
  final int minute;
  final bool enabled;

  int get timeMinutes => hour * 60 + minute;

  PersonalReminder copyWith({
    int? id,
    String? title,
    int? hour,
    int? minute,
    bool? enabled,
  }) {
    return PersonalReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'hour': hour,
    'minute': minute,
    'enabled': enabled,
  };

  factory PersonalReminder.fromJson(Map<String, dynamic> json) {
    return PersonalReminder(
      id: json['id'] as int,
      title: json['title'] as String,
      hour: json['hour'] as int,
      minute: json['minute'] as int,
      enabled: (json['enabled'] as bool?) ?? true,
    );
  }
}

/// Persists customizable [PersonalReminder]s under a single key in Drift
/// `Settings` so no schema migration is required.
class PersonalRemindersRepository {
  PersonalRemindersRepository(this._db);

  static const String storageKey = 'personal_reminders_json';

  final AppDatabase _db;

  Future<List<PersonalReminder>> loadAll() async {
    final raw = await _db.settingsDao.getValue(storageKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => PersonalReminder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveAll(List<PersonalReminder> reminders) async {
    final encoded = jsonEncode(reminders.map((r) => r.toJson()).toList());
    await _db.settingsDao.setValue(storageKey, encoded);
  }
}
