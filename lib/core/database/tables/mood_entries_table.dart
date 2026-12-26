import 'package:drift/drift.dart';

/// Daily MoodSpace check-ins with an optional favourite/encouraging message.
class MoodEntries extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get moodCategory => text()();

  TextColumn get favouriteMessage => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(mood_category)) > 0)',
  ];
}
