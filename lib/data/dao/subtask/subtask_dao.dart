import '../../dto/subtask_dto.dart';

/// Reads and writes the steps of tasks, so that the repository doesn't
/// depend on how or where rows are stored.
abstract interface class SubtaskDao {
  /// Emits the subtasks of the task with [taskId] in the order they were
  /// added, and again whenever one changes.
  Stream<List<SubtaskDto>> streamByTaskId(String taskId);

  /// Adds an unfinished step titled [title] to the task with [taskId].
  Future<void> insert({required String taskId, required String title});

  /// Checks off the subtask with [id], or unchecks it.
  Future<void> update(String id, {required bool isDone});
}
