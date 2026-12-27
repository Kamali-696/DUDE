import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_constants.dart';

/// Filter options for idea workflow status in the UI.
///
/// Reuses the existing Drift schema values (`inbox`/`planned` map to
/// [notStarted]) so no migration is needed.
enum IdeaStatusFilter { all, notStarted, inProgress, completed }

/// User-friendly error thrown by [IdeasRepository].
class IdeaValidationException implements Exception {
  const IdeaValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Coordinates Idea Vault CRUD, validation, and category/status filtering.
class IdeasRepository {
  IdeasRepository(this._db);

  static const List<String> defaultCategories = [
    'General',
    'App',
    'Study',
    'Project',
    'Personal',
  ];

  final AppDatabase _db;

  Stream<List<Idea>> watchAllIdeas() => _db.ideasDao.watchAllIdeas();

  Future<Idea?> getIdeaById(int id) => _db.ideasDao.getIdeaById(id);

  Future<int> createIdea({
    required String title,
    String description = '',
    String category = 'General',
    String priority = IdeaPriority.medium,
    String status = IdeaStatus.inbox,
  }) {
    final cleanTitle = _validate(
      title: title,
      priority: priority,
      status: status,
    );
    final cleanCategory = category.trim().isEmpty ? 'General' : category.trim();

    return _db.ideasDao.insertIdea(
      IdeasCompanion.insert(
        title: cleanTitle,
        description: Value(description.trim()),
        category: Value(cleanCategory),
        priority: Value(priority),
        status: Value(status),
      ),
    );
  }

  Future<void> updateIdea({
    required Idea existing,
    required String title,
    String description = '',
    String category = 'General',
    required String priority,
    required String status,
  }) {
    final cleanTitle = _validate(
      title: title,
      priority: priority,
      status: status,
    );
    final cleanCategory = category.trim().isEmpty ? 'General' : category.trim();

    return _db.ideasDao.updateIdea(
      existing.copyWith(
        title: cleanTitle,
        description: description.trim(),
        category: cleanCategory,
        priority: priority,
        status: status,
      ),
    );
  }

  Future<int> updateStatus(int id, String status) {
    if (!IdeaStatus.all.contains(status)) {
      throw IdeaValidationException('Invalid status: $status');
    }
    return _db.ideasDao.updateStatus(id, status);
  }

  Future<int> deleteIdea(int id) => _db.ideasDao.deleteIdeaById(id);

  static String statusLabel(String status) {
    return switch (status) {
      IdeaStatus.inProgress => 'In Progress',
      IdeaStatus.completed => 'Completed',
      _ => 'Not Started',
    };
  }

  /// Normalizes DB status values into the 3 UI buckets.
  static IdeaStatusFilter bucketForStatus(String status) {
    return switch (status) {
      IdeaStatus.inProgress => IdeaStatusFilter.inProgress,
      IdeaStatus.completed => IdeaStatusFilter.completed,
      _ => IdeaStatusFilter.notStarted,
    };
  }

  static List<String> extractCategories(List<Idea> ideas) {
    final set = {for (final idea in ideas) idea.category};
    final list = set.toList()..sort();
    return list;
  }

  static List<Idea> filterIdeas(
    List<Idea> ideas, {
    required IdeaStatusFilter statusFilter,
    String? category,
  }) {
    return ideas.where((idea) {
      final matchesStatus =
          statusFilter == IdeaStatusFilter.all ||
          bucketForStatus(idea.status) == statusFilter;
      final matchesCategory = category == null || idea.category == category;
      return matchesStatus && matchesCategory;
    }).toList();
  }

  String _validate({
    required String title,
    required String priority,
    required String status,
  }) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw const IdeaValidationException('Idea title cannot be empty.');
    }
    if (!IdeaPriority.all.contains(priority)) {
      throw IdeaValidationException('Invalid priority: $priority');
    }
    if (!IdeaStatus.all.contains(status)) {
      throw IdeaValidationException('Invalid status: $status');
    }
    return cleanTitle;
  }
}
