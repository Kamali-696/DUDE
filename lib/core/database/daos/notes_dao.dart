import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/note_images_table.dart';
import '../tables/notes_table.dart';

part 'notes_dao.g.dart';

/// Data Access Object for [Notes] and their local [NoteImages] paths.
@DriftAccessor(tables: [Notes, NoteImages])
class NotesDao extends DatabaseAccessor<AppDatabase> with _$NotesDaoMixin {
  NotesDao(super.db);

  Future<int> insertNote(NotesCompanion note) {
    return into(notes).insert(note);
  }

  /// Inserts a note and all attached image paths inside a single transaction.
  Future<int> insertNoteWithImages({
    required NotesCompanion note,
    required List<String> imagePaths,
  }) {
    return transaction(() async {
      final noteId = await into(notes).insert(note);
      for (var i = 0; i < imagePaths.length; i++) {
        await into(noteImages).insert(
          NoteImagesCompanion.insert(
            noteId: noteId,
            filePath: imagePaths[i],
            displayOrder: Value(i),
          ),
        );
      }
      return noteId;
    });
  }

  Future<Note?> getNoteById(int id) {
    return (select(notes)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Note>> getAllNotes({bool includeArchived = false}) {
    final query = select(notes)
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.get();
  }

  Stream<List<Note>> watchAllNotes({bool includeArchived = false}) {
    final query = select(notes)
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch();
  }

  Future<bool> updateNote(Note note) {
    return update(notes).replace(note.copyWith(updatedAt: DateTime.now()));
  }

  /// Updates a note and replaces its ordered image paths in one transaction.
  Future<void> updateNoteWithImages({
    required Note note,
    required List<String> imagePaths,
  }) {
    return transaction(() async {
      await update(notes).replace(note.copyWith(updatedAt: DateTime.now()));
      await (delete(noteImages)..where((t) => t.noteId.equals(note.id))).go();
      for (var i = 0; i < imagePaths.length; i++) {
        await into(noteImages).insert(
          NoteImagesCompanion.insert(
            noteId: note.id,
            filePath: imagePaths[i],
            displayOrder: Value(i),
          ),
        );
      }
    });
  }

  Future<int> setArchived(int id, {required bool archived}) {
    return (update(notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
        isArchived: Value(archived),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Deletes a note and cascades its [NoteImages] path rows automatically.
  Future<int> deleteNoteById(int id) {
    return (delete(notes)..where((t) => t.id.equals(id))).go();
  }

  // --- Note image paths ---

  Future<int> addImage(NoteImagesCompanion image) {
    return into(noteImages).insert(image);
  }

  Future<List<NoteImage>> getImagesForNote(int noteId) {
    return (select(noteImages)
          ..where((t) => t.noteId.equals(noteId))
          ..orderBy([(t) => OrderingTerm.asc(t.displayOrder)]))
        .get();
  }

  Stream<List<NoteImage>> watchAllImages() {
    return (select(noteImages)
          ..orderBy([(t) => OrderingTerm.asc(t.displayOrder)]))
        .watch();
  }

  Future<int> deleteImageById(int id) {
    return (delete(noteImages)..where((t) => t.id.equals(id))).go();
  }
}
