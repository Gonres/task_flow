import '../../dto/project_dto.dart';

/// Reads and writes rows of the `projects` table, with no business rules,
/// so that the repository doesn't depend on how or where rows are stored.
abstract interface class ProjectDao {
  /// Emits all rows sorted by name, and again whenever one changes.
  Stream<List<ProjectDto>> streamAll();

  /// Adds a row; the database assigns its id. Throws a
  /// `RepositoryException` when the name is taken.
  Future<void> insert({required String name, required String description});

  /// Changes the given columns of the row with [id] and leaves the others
  /// as they are.
  Future<void> update(String id, {String? name, bool? isArchived});
}
