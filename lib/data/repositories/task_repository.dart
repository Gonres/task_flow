import '../../domain/models/comment.dart';
import '../../domain/models/priority.dart';
import '../../domain/models/scheduled_task.dart';
import '../../domain/models/subtask.dart';
import '../../domain/models/task.dart';
import '../../domain/models/task_draft.dart';
import '../../domain/models/task_status.dart';
import '../../domain/models/task_type.dart';

/// Contract for storing tasks. View models depend only on this, so the
/// backend can be swapped for a fake in tests and during development.
/// Methods throw a `RepositoryException` when the backend rejects a change or
/// can't be reached.
abstract class TaskRepository {
  /// Emits the team's workflow statuses in order, and again whenever one is
  /// added, renamed or removed.
  Stream<List<TaskStatus>> streamStatuses();

  /// Emits the team's task types sorted by name, and again whenever one
  /// changes.
  Stream<List<TaskType>> streamTypes();

  /// Adds a custom status named [name] at workflow position [order] and
  /// returns it. It is never finished, so the end-of-day rule still moves
  /// tasks that are in it.
  Future<TaskStatus> createStatus({required String name, required int order});

  /// Renames the status with [statusId] to [name]. Only admins may do this.
  Future<void> renameStatus({required String statusId, required String name});

  /// Deletes the custom status with [statusId] after moving its tasks to the
  /// first status, so that no task is left without a column. Only admins
  /// may do this, and default statuses can't be deleted.
  Future<void> deleteStatus(String statusId);

  /// Emits the tasks scheduled on [date], highest priority first, and again
  /// whenever any of them changes. [date] must be without time of day.
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date);

  /// Emits the tasks scheduled from [first] to [last] inclusive, day by day,
  /// and again whenever any of them changes, for the calendar (UC-07). Both
  /// dates must be without time of day.
  Stream<List<ScheduledTask>> streamScheduledTasksBetween({
    required DateTime first,
    required DateTime last,
  });

  /// Emits every task of the team once, for the backlog (UC-01): one-time
  /// tasks on their day, recurring tasks on their next day from [today] on.
  /// Emits again whenever any task changes. [today] must be without time of
  /// day.
  Stream<List<ScheduledTask>> streamBacklog(DateTime today);

  /// Moves the one-time task with [taskId] from [from] to [to], keeping its
  /// status and priority. Recurring tasks can't be moved day by day, because
  /// their days follow from the pattern.
  Future<void> moveTask({
    required String taskId,
    required DateTime from,
    required DateTime to,
  });

  /// Stores a new task from [draft] authored by the current user and returns
  /// it. A one-time task is scheduled on its start date right away; the days
  /// of a recurring task follow from its pattern.
  Future<Task> createTask(TaskDraft draft);

  /// Changes what the task with [taskId] is: its title, description,
  /// priority, estimate, type ([typeId] null for none) and project
  /// ([projectId] null for none). Its schedule stays the same; one-time
  /// tasks are moved with [moveTask].
  Future<void> updateTask({
    required String taskId,
    required String title,
    required String description,
    required Priority priority,
    required int estimatedMinutes,
    required String? typeId,
    required String? projectId,
  });

  /// Deletes the task with [taskId] with its days, assignees, subtasks and
  /// comments. Only admins and the task's creator may do this.
  Future<void> deleteTask(String taskId);

  /// Moves the task with [taskId] to the status with [statusId] on [date]
  /// only, so that other days of a recurring task keep their own status.
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  });

  /// Replaces the assignees of the task with [taskId] by [userIds]. Throws a
  /// `RepositoryException` when [userIds] is empty, because every task needs
  /// someone responsible for it.
  Future<void> updateAssignees({
    required String taskId,
    required List<String> userIds,
  });

  /// Emits the subtasks of the task with [taskId] in the order they were
  /// added, and again whenever one is added or checked off.
  Stream<List<Subtask>> streamSubtasks(String taskId);

  /// Adds a step titled [title] to the end of the task with [taskId].
  Future<void> createSubtask({required String taskId, required String title});

  /// Checks off the subtask with [subtaskId], or unchecks it when [isDone]
  /// is false.
  Future<void> updateSubtaskDone({
    required String subtaskId,
    required bool isDone,
  });

  /// Emits the comments on the task with [taskId], oldest first, and again
  /// whenever someone comments.
  Stream<List<Comment>> streamComments(String taskId);

  /// Adds a comment with [text] by the current user to the task with
  /// [taskId].
  Future<void> createComment({required String taskId, required String text});

  /// Applies the end-of-day rule (UC-09): moves every unfinished one-time
  /// task scheduled before [today] to [today] and raises its priority one
  /// level per missed day. Recurring tasks are left alone. Safe to call any
  /// number of times. Returns how many tasks were moved.
  Future<int> processOverdueTasks(DateTime today);
}
