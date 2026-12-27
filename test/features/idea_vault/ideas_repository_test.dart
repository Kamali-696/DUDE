import 'package:drift/native.dart';
import 'package:dude/core/database/app_database.dart';
import 'package:dude/core/database/database_constants.dart';
import 'package:dude/features/idea_vault/data/ideas_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late IdeasRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = IdeasRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('creates, updates, and deletes ideas', () async {
    final id = await repo.createIdea(
      title: '  Offline flashcards  ',
      description: '  Spaced repetition decks  ',
      category: ' Study ',
      priority: IdeaPriority.high,
      status: IdeaStatus.inbox,
    );

    final created = await repo.getIdeaById(id);
    expect(created, isNotNull);
    expect(created!.title, 'Offline flashcards');
    expect(created.description, 'Spaced repetition decks');
    expect(created.category, 'Study');
    expect(created.priority, IdeaPriority.high);
    expect(IdeasRepository.statusLabel(created.status), 'Not Started');

    await repo.updateIdea(
      existing: created,
      title: 'Offline flashcards v2',
      description: 'With audio cues',
      category: 'App',
      priority: IdeaPriority.low,
      status: IdeaStatus.inProgress,
    );
    final updated = await repo.getIdeaById(id);
    expect(updated!.title, 'Offline flashcards v2');
    expect(updated.category, 'App');
    expect(updated.status, IdeaStatus.inProgress);

    await repo.deleteIdea(id);
    expect(await repo.getIdeaById(id), isNull);
  });

  test('validates empty title, priority, and status', () async {
    await expectLater(
      () => repo.createIdea(title: '   '),
      throwsA(isA<IdeaValidationException>()),
    );
    await expectLater(
      () => repo.createIdea(title: 'Idea', priority: 'urgent'),
      throwsA(isA<IdeaValidationException>()),
    );
    await expectLater(
      () => repo.createIdea(title: 'Idea', status: 'archived'),
      throwsA(isA<IdeaValidationException>()),
    );
  });

  test('filters by status (including legacy planned) and category', () async {
    await repo.createIdea(
      title: 'Idea A',
      category: 'App',
      status: IdeaStatus.inbox,
    );
    await repo.createIdea(
      title: 'Idea B',
      category: 'Study',
      status: IdeaStatus.inProgress,
    );
    await repo.createIdea(
      title: 'Idea C',
      category: 'App',
      status: IdeaStatus.completed,
    );

    final all = await repo.watchAllIdeas().first;
    expect(IdeasRepository.extractCategories(all), ['App', 'Study']);

    expect(
      IdeasRepository.filterIdeas(
        all,
        statusFilter: IdeaStatusFilter.notStarted,
      ).map((i) => i.title),
      ['Idea A'],
    );
    expect(
      IdeasRepository.filterIdeas(
        all,
        statusFilter: IdeaStatusFilter.inProgress,
      ).map((i) => i.title),
      ['Idea B'],
    );
    expect(
      IdeasRepository.filterIdeas(
        all,
        statusFilter: IdeaStatusFilter.completed,
        category: 'App',
      ).map((i) => i.title),
      ['Idea C'],
    );
  });
}
