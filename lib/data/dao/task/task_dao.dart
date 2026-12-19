import '../../dto/task_dto.dart';

/// Reads and writes tasks with their assignees, with no business rules
/// beyond what the storage enforces, so that the repository doesn't depend
/// on how or where rows are stored. Methods throw a `RepositoryException`
/// when the storage rejects a change.
abstract interface class TaskDao {
  /// Emits once right away, then whenever a task, an assignee or an
  /// occurrence changes, so that listeners know when to reload. A change to
  /// a recurring task can affect any day, so there's no finer signal.
  Stream<void> streamChanges();

  /// Returns every task of the team.
  Future<List<TaskDto>> listAll();

  /// Returns the tasks with [taskIds] plus every recurring task that starts
  /// on or before [lastDay].
  Future<List<TaskDto>> searchScheduled({
    required Set<String> taskIds,
    required DateTime lastDay,
  });

  /// Stores a task with its assignees, and a one-time task's occurrence on
  /// [startDate], in one transaction. Returns the stored task. [priority]
  /// and [recurrence] are enum names.
  Future<TaskDto> insert({
    required String title,
    required String description,
    required String priority,
    required int estimatedMinutes,
    required String? typeId,
    required String? projectId,
    required String? recurrence,
    required DateTime startDate,
    required List<String> assigneeIds,
  });

  /// Replaces the editable columns of the task with [id]. A null [typeId]
  /// or [projectId] clears it. Throws when the user may not edit the task.
  Future<void> update(
    String id, {
    required String title,
    required String description,
    required String priority,
    required int estimatedMinutes,
    required String? typeId,
    required String? projectId,
  });

  /// Deletes the task with [id] with everything that belongs to it. Throws
  /// when the user may not delete the task.
  Future<void> delete(String id);

  /// Replaces the assignees of the task with [id] in one transaction.
  /// Throws when [userIds] is empty.
  Future<void> updateAssignees(String id, List<String> userIds);

  /// Applies the end-of-day rule for [today] to the whole team in one
  /// transaction and returns how many tasks it moved.
  Future<int> processOverdue(DateTime today);
}
