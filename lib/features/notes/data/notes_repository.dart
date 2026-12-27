import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// User-friendly validation error thrown by [NotesRepository].
class NoteValidationException implements Exception {
  const NoteValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Pairs a [Note] with its ordered local image paths.
class NoteWithImages {
  const NoteWithImages({required this.note, required this.imagePaths});

  final Note note;
  final List<String> imagePaths;
}

/// Coordinates local Notes CRUD, search filtering, and the 3-image limit.
class NotesRepository {
  NotesRepository(this._db);

  static const int maxImagesPerNote = 3;

  final AppDatabase _db;

  Stream<List<Note>> watchAllNotes({bool includeArchived = false}) {
    return _db.notesDao.watchAllNotes(includeArchived: includeArchived);
  }

  Stream<List<NoteImage>> watchAllImages() {
    return _db.notesDao.watchAllImages();
  }

  Future<List<NoteImage>> getImagesForNote(int noteId) {
    return _db.notesDao.getImagesForNote(noteId);
  }

  Future<int> createNote({
    required String title,
    required String content,
    int? subjectId,
    List<String> imagePaths = const [],
  }) {
    final cleanTitle = title.trim();
    final cleanContent = content.trim();
    final cleanPaths = _validateNote(
      title: cleanTitle,
      content: cleanContent,
      imagePaths: imagePaths,
    );

    return _db.notesDao.insertNoteWithImages(
      note: NotesCompanion.insert(
        title: Value(cleanTitle),
        content: Value(cleanContent),
        subjectId: subjectId == null ? const Value.absent() : Value(subjectId),
      ),
      imagePaths: cleanPaths,
    );
  }

  Future<void> updateNote({
    required Note existing,
    required String title,
    required String content,
    int? subjectId,
    List<String> imagePaths = const [],
  }) {
    final cleanTitle = title.trim();
    final cleanContent = content.trim();
    final cleanPaths = _validateNote(
      title: cleanTitle,
      content: cleanContent,
      imagePaths: imagePaths,
    );

    return _db.notesDao.updateNoteWithImages(
      note: existing.copyWith(
        title: cleanTitle,
        content: cleanContent,
        subjectId: Value(subjectId),
      ),
      imagePaths: cleanPaths,
    );
  }

  /// Permanently deletes a note and cascades its [NoteImages] rows.
  Future<int> deleteNote(int id) {
    return _db.notesDao.deleteNoteById(id);
  }

  /// Case-insensitive local search across note title and content.
  static List<NoteWithImages> filterNotes(
    List<NoteWithImages> notes,
    String query,
  ) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return notes;
    return notes.where((item) {
      return item.note.title.toLowerCase().contains(needle) ||
          item.note.content.toLowerCase().contains(needle);
    }).toList();
  }

  List<String> _validateNote({
    required String title,
    required String content,
    required List<String> imagePaths,
  }) {
    if (title.isEmpty && content.isEmpty) {
      throw const NoteValidationException(
        'Enter a title or some content for your note.',
      );
    }
    if (imagePaths.length > maxImagesPerNote) {
      throw const NoteValidationException(
        'You can attach up to $maxImagesPerNote images per note.',
      );
    }
    final cleaned = <String>[];
    for (final raw in imagePaths) {
      final path = raw.trim();
      if (path.isEmpty) {
        throw const NoteValidationException('Image path cannot be empty.');
      }
      cleaned.add(path);
    }
    return cleaned;
  }
}
