import 'package:drift/drift.dart';

/// Key-value storage for lightweight user preferences (e.g., theme mode).
class Settings extends Table {
  TextColumn get key => text()();

  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};

  @override
  List<String> get customConstraints => const [
    'CHECK (length(trim("key")) > 0)',
  ];
}
