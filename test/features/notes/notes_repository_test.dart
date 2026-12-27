import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/features/notes/data/notes_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late NotesRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = NotesRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('creates, updates, and deletes notes with cascaded images', () async {
    final id = await repo.createNote(
      title: '  Algorithms  ',
      content: '  Review graphs and BFS.  ',
      imagePaths: const ['/img/a.png', '/img/b.png'],
    );

    final created = (await repo.watchAllNotes().first).single;
    expect(created.id, id);
    expect(created.title, 'Algorithms');
    expect(created.content, 'Review graphs and BFS.');
    expect(
      (await repo.getImagesForNote(id)).map((i) => i.filePath),
      ['/img/a.png', '/img/b.png'],
    );

    // Update content and image list.
    await repo.updateNote(
      existing: created,
      title: 'Algorithms v2',
      content: 'Added DFS notes.',
      imagePaths: const ['/img/a.png', '/img/b.png', '/img/c.png'],
    );
    final updated = (await repo.watchAllNotes().first).single;
    expect(updated.title, 'Algorithms v2');
    expect(await repo.getImagesForNote(id), hasLength(3));

    // Delete cascades all NoteImages rows.
    await repo.deleteNote(id);
    expect(await repo.watchAllNotes().first, isEmpty);
    expect(await repo.getImagesForNote(id), isEmpty);
  });

  test('validates empty notes, blank image paths, and 3-image limit', () async {
    await expectLater(
      () => repo.createNote(title: '   ', content: ''),
      throwsA(isA<NoteValidationException>()),
    );

    await expectLater(
      () => repo.createNote(
        title: 'Blank image',
        content: 'Body',
        imagePaths: const ['/ok.png', '   '],
      ),
      throwsA(isA<NoteValidationException>()),
    );

    // 4 images must be rejected on create.
    await expectLater(
      () => repo.createNote(
        title: 'Too many',
        content: 'Body',
        imagePaths: const ['/1.png', '/2.png', '/3.png', '/4.png'],
      ),
      throwsA(isA<NoteValidationException>()),
    );

    // 4 images must also be rejected on update.
    final id = await repo.createNote(title: 'Valid', content: 'Body');
    final existing = (await repo.watchAllNotes().first).single;
    await expectLater(
      () => repo.updateNote(
        existing: existing,
        title: 'Valid',
        content: 'Body',
        imagePaths: const ['/1.png', '/2.png', '/3.png', '/4.png'],
      ),
      throwsA(isA<NoteValidationException>()),
    );
    expect(await repo.getImagesForNote(id), isEmpty);
  });

  test('filters notes case-insensitively by title and content', () async {
    await repo.createNote(
      title: 'Operating Systems',
      content: 'Deadlock avoidance notes',
    );
    await repo.createNote(
      title: 'UI Design',
      content: 'Pastel minimalist spacing scale',
    );

    final notes = await repo.watchAllNotes().first;
    final wrapped = [
      for (final n in notes) NoteWithImages(note: n, imagePaths: const []),
    ];

    expect(NotesRepository.filterNotes(wrapped, 'deadlock'), hasLength(1));
    expect(NotesRepository.filterNotes(wrapped, 'UI DESIGN'), hasLength(1));
    expect(NotesRepository.filterNotes(wrapped, ''), hasLength(2));
    expect(NotesRepository.filterNotes(wrapped, 'missing'), isEmpty);
  });
}
