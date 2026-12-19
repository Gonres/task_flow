import '../../dto/task_status_dto.dart';

/// Reads and writes the team's workflow statuses, with no business rules,
/// so that the repository doesn't depend on how or where rows are stored.
abstract interface class TaskStatusDao {
  /// Emits all statuses by sort order, and again whenever one changes.
  Stream<List<TaskStatusDto>> streamAll();

  /// Adds a custom, unfinished status and returns it with its new id.
  Future<TaskStatusDto> insert({required String name, required int sortOrder});

  /// Renames the status with [id].
  Future<void> update(String id, {required String name});

  /// Moves the tasks of the custom status with [id] to the first status and
  /// deletes it, in one transaction. Throws a `RepositoryException` for a
  /// default status.
  Future<void> delete(String id);
}
