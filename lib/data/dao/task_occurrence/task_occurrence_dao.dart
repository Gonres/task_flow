import '../../dto/task_occurrence_dto.dart';

/// Reads and writes the stored days of tasks, so that the repository
/// doesn't depend on how or where rows are stored.
abstract interface class TaskOccurrenceDao {
  /// Returns every stored occurrence of every task.
  Future<List<TaskOccurrenceDto>> listAll();

  /// Returns the occurrences from [first] to [last] inclusive.
  Future<List<TaskOccurrenceDto>> searchBetween({
    required DateTime first,
    required DateTime last,
  });

  /// Sets the status of the task with [taskId] on [date], storing the day
  /// first when it isn't stored yet.
  Future<void> upsertStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  });

  /// Moves the occurrence of the task with [taskId] from [from] to [to].
  /// Does nothing when no occurrence is stored on [from].
  Future<void> updateDate({
    required String taskId,
    required DateTime from,
    required DateTime to,
  });
}
