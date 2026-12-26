import 'package:drift/drift.dart';

import 'notes_table.dart';

/// References to local image files attached to a [Notes] row.
///
/// Only the filesystem path is stored in SQLite — never raw image bytes — so
/// the database remains small and fast. Deleting a note cascades its image
/// reference rows cleanly.
class NoteImages extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get noteId =>
      integer().references(Notes, #id, onDelete: KeyAction.cascade)();

  TextColumn get filePath => text()();

  IntColumn get displayOrder => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(file_path)) > 0)',
    'CHECK (display_order >= 0)',
  ];
}
