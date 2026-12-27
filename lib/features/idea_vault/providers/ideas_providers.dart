import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/ideas_repository.dart';

/// Repository provider backed by the shared [appDatabaseProvider].
final ideasRepositoryProvider = Provider<IdeasRepository>((ref) {
  return IdeasRepository(ref.watch(appDatabaseProvider));
});

/// Selected status filter on the Idea Vault screen.
class IdeaStatusFilterNotifier extends Notifier<IdeaStatusFilter> {
  @override
  IdeaStatusFilter build() => IdeaStatusFilter.all;

  void select(IdeaStatusFilter filter) => state = filter;
}

final ideaStatusFilterProvider =
    NotifierProvider<IdeaStatusFilterNotifier, IdeaStatusFilter>(
      IdeaStatusFilterNotifier.new,
    );

/// Selected category filter (`null` means all categories).
class IdeaCategoryFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? category) => state = category;
}

final ideaCategoryFilterProvider =
    NotifierProvider<IdeaCategoryFilterNotifier, String?>(
      IdeaCategoryFilterNotifier.new,
    );

/// Reactive stream of all ideas (newest first).
final allIdeasProvider = StreamProvider<List<Idea>>((ref) {
  return ref.watch(ideasRepositoryProvider).watchAllIdeas();
});

/// Filtered list of ideas matching status and category filters.
final filteredIdeasProvider = Provider<AsyncValue<List<Idea>>>((ref) {
  final ideasAsync = ref.watch(allIdeasProvider);
  final statusFilter = ref.watch(ideaStatusFilterProvider);
  final categoryFilter = ref.watch(ideaCategoryFilterProvider);

  return ideasAsync.whenData(
    (ideas) => IdeasRepository.filterIdeas(
      ideas,
      statusFilter: statusFilter,
      category: categoryFilter,
    ),
  );
});
