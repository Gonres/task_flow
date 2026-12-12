import '../../domain/models/scheduled_task.dart';
import '../../domain/models/task.dart';
import '../../domain/models/task_draft.dart';
import '../../domain/models/task_status.dart';

/// Contract for storing tasks. View models depend only on this, so the
/// backend can be swapped for a fake in tests and during development.
/// Methods throw a `TaskException` when the backend rejects a change or
/// can't be reached.
abstract class TaskRepository {
  /// Emits the team's workflow statuses in order, and again whenever one is
  /// added, renamed or removed.
  Stream<List<TaskStatus>> streamStatuses();

  /// Adds a custom status named [name] at workflow position [order] and
  /// returns it. It is never finished, so the end-of-day rule still moves
  /// tasks that are in it.
  Future<TaskStatus> createStatus({required String name, required int order});

  /// Emits the tasks scheduled on [date], highest priority first, and again
  /// whenever any of them changes. [date] must be without time of day.
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date);

  /// Stores a new task from [draft] authored by the current user and returns
  /// it. A one-time task is scheduled on its start date right away; the days
  /// of a recurring task follow from its pattern.
  Future<Task> createTask(TaskDraft draft);

  /// Moves the task with [taskId] to the status with [statusId] on [date]
  /// only, so that other days of a recurring task keep their own status.
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  });
}
