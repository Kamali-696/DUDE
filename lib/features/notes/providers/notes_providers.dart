import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/note_image_storage.dart';
import '../data/notes_repository.dart';

/// Repository provider backed by the shared [appDatabaseProvider].
final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepository(ref.watch(appDatabaseProvider));
});

/// Persistent app-managed storage for note images.
final noteImageStorageProvider = Provider<NoteImageStorage>((ref) {
  return NoteImageStorage();
});

/// Camera & gallery picker provider (override in tests with a fake picker).
final noteImagePickerProvider = Provider<NoteImagePicker>((ref) {
  return DeviceNoteImagePicker(storage: ref.watch(noteImageStorageProvider));
});

/// Current search query entered on the Notes screen.
class NotesSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

final notesSearchQueryProvider =
    NotifierProvider<NotesSearchQueryNotifier, String>(
      NotesSearchQueryNotifier.new,
    );

/// Reactive stream of all active notes (newest updated first).
final allNotesProvider = StreamProvider<List<Note>>((ref) {
  return ref.watch(notesRepositoryProvider).watchAllNotes();
});

/// Reactive stream of all attached note image paths.
final allNoteImagesProvider = StreamProvider<List<NoteImage>>((ref) {
  return ref.watch(notesRepositoryProvider).watchAllImages();
});

/// Combines active notes with their ordered image paths.
final notesWithImagesProvider = Provider<AsyncValue<List<NoteWithImages>>>((
  ref,
) {
  final notesAsync = ref.watch(allNotesProvider);
  final imagesAsync = ref.watch(allNoteImagesProvider);

  if (notesAsync.hasError) {
    return AsyncValue.error(notesAsync.error!, notesAsync.stackTrace!);
  }
  if (imagesAsync.hasError) {
    return AsyncValue.error(imagesAsync.error!, imagesAsync.stackTrace!);
  }
  if (!notesAsync.hasValue || !imagesAsync.hasValue) {
    return const AsyncValue.loading();
  }

  final byNote = <int, List<String>>{};
  for (final img in imagesAsync.requireValue) {
    byNote.putIfAbsent(img.noteId, () => []).add(img.filePath);
  }

  return AsyncValue.data([
    for (final note in notesAsync.requireValue)
      NoteWithImages(note: note, imagePaths: byNote[note.id] ?? const []),
  ]);
});

/// Filtered list of notes matching [notesSearchQueryProvider].
final filteredNotesProvider = Provider<AsyncValue<List<NoteWithImages>>>((ref) {
  final notesAsync = ref.watch(notesWithImagesProvider);
  final query = ref.watch(notesSearchQueryProvider);

  return notesAsync.whenData(
    (items) => NotesRepository.filterNotes(items, query),
  );
});
