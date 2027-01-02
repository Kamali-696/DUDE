import 'package:drift/drift.dart';

/// Standalone tasks and assignments with optional deadlines.
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get title => text()();

  TextColumn get description => text().withDefault(const Constant(''))();

  /// When the task is due or, if [startsAt] is set, when it ends.
  /// A time of 00:00 means no particular time that day.
  DateTimeColumn get deadline => dateTime().nullable()();

  /// Start of a planned time slot, on the same day as [deadline].
  DateTimeColumn get startsAt => dateTime().nullable()();

  TextColumn get priority => text().withDefault(const Constant('medium'))();

  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  List<String> get customConstraints => const [
    'CHECK (length(trim(title)) > 0)',
    "CHECK (priority IN ('low', 'medium', 'high'))",
  ];
}
