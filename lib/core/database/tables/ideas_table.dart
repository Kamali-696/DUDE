import 'package:drift/drift.dart';

/// Ideas stored in the Idea Vault with category, priority, and workflow status.
class Ideas extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get title => text()();

  TextColumn get description => text().withDefault(const Constant(''))();

  TextColumn get category => text().withDefault(const Constant('General'))();

  TextColumn get priority => text().withDefault(const Constant('medium'))();

  TextColumn get status => text().withDefault(const Constant('inbox'))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => const [
    'CHECK (length(trim(title)) > 0)',
    "CHECK (priority IN ('low', 'medium', 'high'))",
    "CHECK (status IN ('inbox', 'planned', 'in_progress', 'completed'))",
  ];
}
