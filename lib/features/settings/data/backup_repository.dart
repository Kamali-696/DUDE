import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/migrations/app_migrations.dart';

/// Current version of Dude's JSON backup envelope format.
const int kBackupFormatVersion = 1;

/// Identifier embedded in every Dude backup file to reject unrelated JSON.
const String kBackupAppId = 'dude';

/// Thrown when a backup file cannot be parsed or fails validation before
/// replacing local data.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Summary of the records contained in a validated backup file.
class BackupValidationSummary {
  const BackupValidationSummary({
    required this.schemaVersion,
    required this.exportedAt,
    required this.subjects,
    required this.timetableEntries,
    required this.timetableExceptions,
    required this.attendanceRecords,
    required this.notes,
    required this.noteImages,
    required this.tasks,
    required this.ideas,
    required this.moodEntries,
    required this.settings,
  });

  final int schemaVersion;
  final DateTime? exportedAt;
  final int subjects;
  final int timetableEntries;
  final int timetableExceptions;
  final int attendanceRecords;
  final int notes;
  final int noteImages;
  final int tasks;
  final int ideas;
  final int moodEntries;
  final int settings;

  int get totalRecords =>
      subjects +
      timetableEntries +
      timetableExceptions +
      attendanceRecords +
      notes +
      noteImages +
      tasks +
      ideas +
      moodEntries +
      settings;
}

/// Validated backup payload ready to be restored inside a single transaction.
class ParsedBackup {
  const ParsedBackup({
    required this.summary,
    required this.subjects,
    required this.timetableEntries,
    required this.timetableExceptions,
    required this.attendanceRecords,
    required this.notes,
    required this.noteImages,
    required this.tasks,
    required this.ideas,
    required this.moodEntries,
    required this.settings,
  });

  final BackupValidationSummary summary;
  final List<SubjectsCompanion> subjects;
  final List<TimetableEntriesCompanion> timetableEntries;
  final List<TimetableExceptionsCompanion> timetableExceptions;
  final List<AttendanceRecordsCompanion> attendanceRecords;
  final List<NotesCompanion> notes;
  final List<NoteImagesCompanion> noteImages;
  final List<TasksCompanion> tasks;
  final List<IdeasCompanion> ideas;
  final List<MoodEntriesCompanion> moodEntries;
  final List<SettingsCompanion> settings;
}

/// Exports and restores all local Drift tables using a validated, versioned
/// JSON format.
///
/// Restores execute inside a single SQLite transaction so any failure rolls
/// back cleanly and preserves existing data.
class BackupRepository {
  const BackupRepository(this._db);

  final AppDatabase _db;

  static const String _tableSubjects = 'subjects';
  static const String _tableTimetableEntries = 'timetable_entries';
  static const String _tableTimetableExceptions = 'timetable_exceptions';
  static const String _tableAttendanceRecords = 'attendance_records';
  static const String _tableNotes = 'notes';
  static const String _tableNoteImages = 'note_images';
  static const String _tableTasks = 'tasks';
  static const String _tableIdeas = 'ideas';
  static const String _tableMoodEntries = 'mood_entries';
  static const String _tableSettings = 'settings';

  /// Exports the entire local database to a formatted JSON string.
  Future<String> exportJson({DateTime? now}) async {
    final subjects = await _db.select(_db.subjects).get();
    final timetableEntries = await _db.select(_db.timetableEntries).get();
    final timetableExceptions = await _db.select(_db.timetableExceptions).get();
    final attendanceRecords = await _db.select(_db.attendanceRecords).get();
    final notes = await _db.select(_db.notes).get();
    final noteImages = await _db.select(_db.noteImages).get();
    final tasks = await _db.select(_db.tasks).get();
    final ideas = await _db.select(_db.ideas).get();
    final moodEntries = await _db.select(_db.moodEntries).get();
    final settings = await _db.select(_db.settings).get();

    final payload = <String, Object?>{
      'app': kBackupAppId,
      'formatVersion': kBackupFormatVersion,
      'schemaVersion': kAppDatabaseSchemaVersion,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'tables': <String, Object?>{
        _tableSubjects: [
          for (final r in subjects)
            {
              'id': r.id,
              'name': r.name,
              'code': r.code,
              'attendanceThreshold': r.attendanceThreshold,
              'isArchived': r.isArchived,
            },
        ],
        _tableTimetableEntries: [
          for (final r in timetableEntries)
            {
              'id': r.id,
              'dayOfWeek': r.dayOfWeek,
              'subjectId': r.subjectId,
              'startTimeMinutes': r.startTimeMinutes,
              'endTimeMinutes': r.endTimeMinutes,
              'isLab': r.isLab,
              'isActive': r.isActive,
            },
        ],
        _tableTimetableExceptions: [
          for (final r in timetableExceptions)
            {
              'id': r.id,
              'date': r.date,
              'exceptionType': r.exceptionType,
              'timetableEntryId': r.timetableEntryId,
              'subjectId': r.subjectId,
              'startTimeMinutes': r.startTimeMinutes,
              'endTimeMinutes': r.endTimeMinutes,
              'isLab': r.isLab,
              'reason': r.reason,
              'createdAt': r.createdAt.toIso8601String(),
            },
        ],
        _tableAttendanceRecords: [
          for (final r in attendanceRecords)
            {
              'id': r.id,
              'subjectId': r.subjectId,
              'date': r.date,
              'status': r.status,
              'timetableEntryId': r.timetableEntryId,
              'timetableExceptionId': r.timetableExceptionId,
              'remarks': r.remarks,
              'createdAt': r.createdAt.toIso8601String(),
              'updatedAt': r.updatedAt.toIso8601String(),
            },
        ],
        _tableNotes: [
          for (final r in notes)
            {
              'id': r.id,
              'title': r.title,
              'content': r.content,
              'subjectId': r.subjectId,
              'createdAt': r.createdAt.toIso8601String(),
              'updatedAt': r.updatedAt.toIso8601String(),
              'isArchived': r.isArchived,
            },
        ],
        _tableNoteImages: [
          for (final r in noteImages)
            {
              'id': r.id,
              'noteId': r.noteId,
              'filePath': r.filePath,
              'displayOrder': r.displayOrder,
            },
        ],
        _tableTasks: [
          for (final r in tasks)
            {
              'id': r.id,
              'title': r.title,
              'description': r.description,
              'deadline': r.deadline?.toIso8601String(),
              'startsAt': r.startsAt?.toIso8601String(),
              'priority': r.priority,
              'isCompleted': r.isCompleted,
              'createdAt': r.createdAt.toIso8601String(),
              'isArchived': r.isArchived,
            },
        ],
        _tableIdeas: [
          for (final r in ideas)
            {
              'id': r.id,
              'title': r.title,
              'description': r.description,
              'category': r.category,
              'priority': r.priority,
              'status': r.status,
              'createdAt': r.createdAt.toIso8601String(),
            },
        ],
        _tableMoodEntries: [
          for (final r in moodEntries)
            {
              'id': r.id,
              'moodCategory': r.moodCategory,
              'favouriteMessage': r.favouriteMessage,
              'createdAt': r.createdAt.toIso8601String(),
            },
        ],
        _tableSettings: [
          for (final r in settings) {'key': r.key, 'value': r.value},
        ],
      },
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Parses and validates a raw JSON backup without modifying the database.
  ///
  /// Throws [BackupFormatException] with a human-readable explanation if the
  /// file is malformed, belongs to another app, uses an unsupported version,
  /// or contains invalid rows.
  ParsedBackup parseAndValidate(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const BackupFormatException('The selected file is not valid JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupFormatException(
        'Invalid backup format: expected a JSON object.',
      );
    }

    if (decoded['app'] != kBackupAppId) {
      throw const BackupFormatException('This file is not a Dude backup.');
    }

    final formatVersion = decoded['formatVersion'];
    if (formatVersion is! int || formatVersion > kBackupFormatVersion) {
      throw const BackupFormatException('Unsupported backup format version.');
    }

    final schemaVersion = decoded['schemaVersion'];
    if (schemaVersion is! int || schemaVersion < 1) {
      throw const BackupFormatException(
        'Missing or invalid backup schema version.',
      );
    }
    if (schemaVersion > kAppDatabaseSchemaVersion) {
      throw const BackupFormatException(
        'This backup was created by a newer version of Dude.',
      );
    }

    final exportedAtRaw = decoded['exportedAt'];
    final exportedAt = exportedAtRaw is String
        ? DateTime.tryParse(exportedAtRaw)
        : null;

    final tables = decoded['tables'];
    if (tables is! Map<String, dynamic>) {
      throw const BackupFormatException(
        'Invalid backup format: missing tables section.',
      );
    }

    final subjects = [
      for (final row in _requireRows(tables, _tableSubjects))
        SubjectsCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableSubjects)),
          name: _requireNonEmptyString(row, 'name', _tableSubjects),
          code: Value(_optionalString(row, 'code', _tableSubjects)),
          attendanceThreshold: Value(
            _optionalDouble(row, 'attendanceThreshold', _tableSubjects),
          ),
          isArchived: Value(_requireBool(row, 'isArchived', _tableSubjects)),
        ),
    ];

    final timetableEntries = [
      for (final row in _requireRows(tables, _tableTimetableEntries))
        TimetableEntriesCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableTimetableEntries)),
          dayOfWeek: _requireInt(row, 'dayOfWeek', _tableTimetableEntries),
          subjectId: _requireInt(row, 'subjectId', _tableTimetableEntries),
          startTimeMinutes: _requireInt(
            row,
            'startTimeMinutes',
            _tableTimetableEntries,
          ),
          endTimeMinutes: _requireInt(
            row,
            'endTimeMinutes',
            _tableTimetableEntries,
          ),
          isLab: Value(_requireBool(row, 'isLab', _tableTimetableEntries)),
          isActive: Value(
            _requireBool(row, 'isActive', _tableTimetableEntries),
          ),
        ),
    ];

    final timetableExceptions = [
      for (final row in _requireRows(tables, _tableTimetableExceptions))
        TimetableExceptionsCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableTimetableExceptions)),
          date: _requireNonEmptyString(row, 'date', _tableTimetableExceptions),
          exceptionType: _requireNonEmptyString(
            row,
            'exceptionType',
            _tableTimetableExceptions,
          ),
          timetableEntryId: Value(
            _optionalInt(row, 'timetableEntryId', _tableTimetableExceptions),
          ),
          subjectId: Value(
            _optionalInt(row, 'subjectId', _tableTimetableExceptions),
          ),
          startTimeMinutes: Value(
            _optionalInt(row, 'startTimeMinutes', _tableTimetableExceptions),
          ),
          endTimeMinutes: Value(
            _optionalInt(row, 'endTimeMinutes', _tableTimetableExceptions),
          ),
          isLab: Value(_requireBool(row, 'isLab', _tableTimetableExceptions)),
          reason: Value(
            _optionalString(row, 'reason', _tableTimetableExceptions),
          ),
          createdAt: Value(
            _requireDateTime(row, 'createdAt', _tableTimetableExceptions),
          ),
        ),
    ];

    final attendanceRecords = [
      for (final row in _requireRows(tables, _tableAttendanceRecords))
        AttendanceRecordsCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableAttendanceRecords)),
          subjectId: _requireInt(row, 'subjectId', _tableAttendanceRecords),
          date: _requireNonEmptyString(row, 'date', _tableAttendanceRecords),
          status: Value(
            _requireNonEmptyString(row, 'status', _tableAttendanceRecords),
          ),
          timetableEntryId: Value(
            _optionalInt(row, 'timetableEntryId', _tableAttendanceRecords),
          ),
          timetableExceptionId: Value(
            _optionalInt(row, 'timetableExceptionId', _tableAttendanceRecords),
          ),
          remarks: Value(
            _optionalString(row, 'remarks', _tableAttendanceRecords),
          ),
          createdAt: Value(
            _requireDateTime(row, 'createdAt', _tableAttendanceRecords),
          ),
          updatedAt: Value(
            _requireDateTime(row, 'updatedAt', _tableAttendanceRecords),
          ),
        ),
    ];

    final notes = [
      for (final row in _requireRows(tables, _tableNotes))
        NotesCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableNotes)),
          title: Value(_requireString(row, 'title', _tableNotes)),
          content: Value(_requireString(row, 'content', _tableNotes)),
          subjectId: Value(_optionalInt(row, 'subjectId', _tableNotes)),
          createdAt: Value(_requireDateTime(row, 'createdAt', _tableNotes)),
          updatedAt: Value(_requireDateTime(row, 'updatedAt', _tableNotes)),
          isArchived: Value(_requireBool(row, 'isArchived', _tableNotes)),
        ),
    ];

    final noteImages = [
      for (final row in _requireRows(tables, _tableNoteImages))
        NoteImagesCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableNoteImages)),
          noteId: _requireInt(row, 'noteId', _tableNoteImages),
          filePath: _requireNonEmptyString(row, 'filePath', _tableNoteImages),
          displayOrder: Value(
            _requireInt(row, 'displayOrder', _tableNoteImages),
          ),
        ),
    ];

    final tasks = [
      for (final row in _requireRows(tables, _tableTasks))
        TasksCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableTasks)),
          title: _requireNonEmptyString(row, 'title', _tableTasks),
          description: Value(_requireString(row, 'description', _tableTasks)),
          deadline: Value(_optionalDateTime(row, 'deadline', _tableTasks)),
          // Missing in backups made before tasks had start times.
          startsAt: Value(_optionalDateTime(row, 'startsAt', _tableTasks)),
          priority: Value(_requireString(row, 'priority', _tableTasks)),
          isCompleted: Value(_requireBool(row, 'isCompleted', _tableTasks)),
          createdAt: Value(_requireDateTime(row, 'createdAt', _tableTasks)),
          isArchived: Value(_requireBool(row, 'isArchived', _tableTasks)),
        ),
    ];

    final ideas = [
      for (final row in _requireRows(tables, _tableIdeas))
        IdeasCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableIdeas)),
          title: _requireNonEmptyString(row, 'title', _tableIdeas),
          description: Value(_requireString(row, 'description', _tableIdeas)),
          category: Value(_requireString(row, 'category', _tableIdeas)),
          priority: Value(_requireString(row, 'priority', _tableIdeas)),
          status: Value(_requireString(row, 'status', _tableIdeas)),
          createdAt: Value(_requireDateTime(row, 'createdAt', _tableIdeas)),
        ),
    ];

    final moodEntries = [
      for (final row in _requireRows(tables, _tableMoodEntries))
        MoodEntriesCompanion.insert(
          id: Value(_requireInt(row, 'id', _tableMoodEntries)),
          moodCategory: _requireNonEmptyString(
            row,
            'moodCategory',
            _tableMoodEntries,
          ),
          favouriteMessage: Value(
            _optionalString(row, 'favouriteMessage', _tableMoodEntries),
          ),
          createdAt: Value(
            _requireDateTime(row, 'createdAt', _tableMoodEntries),
          ),
        ),
    ];

    final settings = [
      for (final row in _requireRows(tables, _tableSettings))
        SettingsCompanion.insert(
          key: _requireNonEmptyString(row, 'key', _tableSettings),
          value: _requireString(row, 'value', _tableSettings),
        ),
    ];

    return ParsedBackup(
      summary: BackupValidationSummary(
        schemaVersion: schemaVersion,
        exportedAt: exportedAt,
        subjects: subjects.length,
        timetableEntries: timetableEntries.length,
        timetableExceptions: timetableExceptions.length,
        attendanceRecords: attendanceRecords.length,
        notes: notes.length,
        noteImages: noteImages.length,
        tasks: tasks.length,
        ideas: ideas.length,
        moodEntries: moodEntries.length,
        settings: settings.length,
      ),
      subjects: subjects,
      timetableEntries: timetableEntries,
      timetableExceptions: timetableExceptions,
      attendanceRecords: attendanceRecords,
      notes: notes,
      noteImages: noteImages,
      tasks: tasks,
      ideas: ideas,
      moodEntries: moodEntries,
      settings: settings,
    );
  }

  /// Replaces all local database tables with the contents of [backup] inside a
  /// single transaction. If any constraint fails, SQLite rolls back and leaves
  /// all existing data untouched.
  Future<void> restore(ParsedBackup backup) async {
    await _db.transaction(() async {
      // Delete in reverse foreign-key order.
      await _db.delete(_db.noteImages).go();
      await _db.delete(_db.notes).go();
      await _db.delete(_db.attendanceRecords).go();
      await _db.delete(_db.timetableExceptions).go();
      await _db.delete(_db.timetableEntries).go();
      await _db.delete(_db.subjects).go();
      await _db.delete(_db.tasks).go();
      await _db.delete(_db.ideas).go();
      await _db.delete(_db.moodEntries).go();
      await _db.delete(_db.settings).go();

      // Re-insert in foreign-key dependency order preserving original IDs.
      await _db.batch((batch) {
        batch.insertAll(_db.subjects, backup.subjects);
        batch.insertAll(_db.timetableEntries, backup.timetableEntries);
        batch.insertAll(_db.timetableExceptions, backup.timetableExceptions);
        batch.insertAll(_db.attendanceRecords, backup.attendanceRecords);
        batch.insertAll(_db.notes, backup.notes);
        batch.insertAll(_db.noteImages, backup.noteImages);
        batch.insertAll(_db.tasks, backup.tasks);
        batch.insertAll(_db.ideas, backup.ideas);
        batch.insertAll(_db.moodEntries, backup.moodEntries);
        batch.insertAll(_db.settings, backup.settings);
      });
    });
  }

  /// Convenience helper that validates [rawJson] and restores it atomically.
  Future<BackupValidationSummary> restoreFromJson(String rawJson) async {
    final parsed = parseAndValidate(rawJson);
    await restore(parsed);
    return parsed.summary;
  }

  /// Generates a default filename such as `dude_backup_2026-12-27.json`.
  static String defaultFileName({DateTime? now}) {
    final d = now ?? DateTime.now();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return 'dude_backup_$y-$m-$day.json';
  }

  static List<Map<String, dynamic>> _requireRows(
    Map<String, dynamic> tables,
    String tableName,
  ) {
    final raw = tables[tableName];
    if (raw is! List) {
      throw BackupFormatException(
        'Invalid backup format: missing or invalid "$tableName" table.',
      );
    }
    return [
      for (final item in raw)
        item is Map<String, dynamic>
            ? item
            : throw BackupFormatException(
                'Invalid backup format: malformed row in "$tableName".',
              ),
    ];
  }

  static int _requireInt(Map<String, dynamic> row, String key, String table) {
    final v = row[key];
    if (v is int) return v;
    throw BackupFormatException('Invalid "$key" value in "$table".');
  }

  static int? _optionalInt(Map<String, dynamic> row, String key, String table) {
    final v = row[key];
    if (v == null) return null;
    if (v is int) return v;
    throw BackupFormatException('Invalid "$key" value in "$table".');
  }

  static double? _optionalDouble(
    Map<String, dynamic> row,
    String key,
    String table,
  ) {
    final v = row[key];
    if (v == null) return null;
    if (v is num) return v.toDouble();
    throw BackupFormatException('Invalid "$key" value in "$table".');
  }

  static bool _requireBool(Map<String, dynamic> row, String key, String table) {
    final v = row[key];
    if (v is bool) return v;
    throw BackupFormatException('Invalid "$key" value in "$table".');
  }

  static String _requireString(
    Map<String, dynamic> row,
    String key,
    String table,
  ) {
    final v = row[key];
    if (v is String) return v;
    throw BackupFormatException('Invalid "$key" value in "$table".');
  }

  static String _requireNonEmptyString(
    Map<String, dynamic> row,
    String key,
    String table,
  ) {
    final v = _requireString(row, key, table);
    if (v.trim().isEmpty) {
      throw BackupFormatException('Empty "$key" value in "$table".');
    }
    return v;
  }

  static String? _optionalString(
    Map<String, dynamic> row,
    String key,
    String table,
  ) {
    final v = row[key];
    if (v == null) return null;
    if (v is String) return v;
    throw BackupFormatException('Invalid "$key" value in "$table".');
  }

  static DateTime _requireDateTime(
    Map<String, dynamic> row,
    String key,
    String table,
  ) {
    final v = row[key];
    if (v is String) {
      final parsed = DateTime.tryParse(v);
      if (parsed != null) return parsed;
    }
    throw BackupFormatException('Invalid date "$key" in "$table".');
  }

  static DateTime? _optionalDateTime(
    Map<String, dynamic> row,
    String key,
    String table,
  ) {
    final v = row[key];
    if (v == null) return null;
    if (v is String) {
      final parsed = DateTime.tryParse(v);
      if (parsed != null) return parsed;
    }
    throw BackupFormatException('Invalid date "$key" in "$table".');
  }
}
