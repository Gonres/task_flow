import '../../../domain/models/comment.dart';
import '../../../domain/models/escalation.dart';
import '../../../domain/models/priority.dart';
import '../../../domain/models/recurrence_frequency.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/subtask.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/task_draft.dart';
import '../../../domain/models/task_occurrence.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/task_type.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/schedule_backlog.dart';
import '../../../domain/services/schedule_range.dart';
import '../../dao/comment/comment_dao.dart';
import '../../dao/subtask/subtask_dao.dart';
import '../../dao/task/task_dao.dart';
import '../../dao/task_occurrence/task_occurrence_dao.dart';
import '../../dao/task_status/task_status_dao.dart';
import '../../dao/task_type/task_type_dao.dart';
import '../../dto/comment_dto.dart';
import '../../dto/subtask_dto.dart';
import '../../dto/task_dto.dart';
import '../../dto/task_occurrence_dto.dart';
import '../../dto/task_status_dto.dart';
import '../../dto/task_type_dto.dart';

/// The team's tasks with their statuses, types, days, subtasks and
/// comments, stored through DAOs. Turns rows into domain models and works
/// out which task falls on which day, so that this works with any storage
/// the DAOs hide. Methods throw a `RepositoryException` when the storage
/// rejects a change or can't be reached.
class TaskRepository({
  required this._statuses,
  required this._types,
  required this._tasks,
  required this._occurrences,
  required this._subtasks,
  required this._comments,
}) {
  final TaskStatusDao _statuses;
  final TaskTypeDao _types;
  final TaskDao _tasks;
  final TaskOccurrenceDao _occurrences;
  final SubtaskDao _subtasks;
  final CommentDao _comments;

  /// Emits the team's workflow statuses in order, and again whenever one is
  /// added, renamed or removed.
  Stream<List<TaskStatus>> streamStatuses() {
    return _statuses.streamAll().map(_toStatuses);
  }

  /// Emits the team's task types sorted by name, and again whenever one
  /// changes.
  Stream<List<TaskType>> streamTypes() {
    return _types.streamAll().map(_toTypes);
  }

  /// Adds a custom status named [name] at workflow position [order] and
  /// returns it. It is never finished, so the end-of-day rule still moves
  /// tasks that are in it.
  Future<TaskStatus> createStatus({
    required String name,
    required int order,
  }) async {
    return _toStatus(await _statuses.insert(name: name, sortOrder: order));
  }

  /// Renames the status with [statusId] to [name]. Only admins may do this.
  Future<void> renameStatus({required String statusId, required String name}) {
    return _statuses.update(statusId, name: name);
  }

  /// Deletes the custom status with [statusId] after moving its tasks to the
  /// first status, so that no task is left without a column. Only admins
  /// may do this, and default statuses can't be deleted.
  Future<void> deleteStatus(String statusId) {
    return _statuses.delete(statusId);
  }

  /// Emits the tasks scheduled on [date], highest priority first, and again
  /// whenever any of them changes. [date] must be without time of day.
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date) {
    return streamScheduledTasksBetween(first: date, last: date);
  }

  /// Emits the tasks scheduled from [first] to [last] inclusive, day by day,
  /// and again whenever any of them changes, for the calendar (UC-07). Both
  /// dates must be without time of day. Reloads on any task change, because
  /// a change to a recurring task can affect any day.
  Stream<List<ScheduledTask>> streamScheduledTasksBetween({
    required DateTime first,
    required DateTime last,
  }) {
    return _tasks.streamChanges().asyncMap((_) {
      return _fetchScheduledTasks(first, last);
    });
  }

  /// Emits every task of the team once, for the backlog (UC-01): one-time
  /// tasks on their day, recurring tasks on their next day from [today] on.
  /// Emits again whenever any task changes. [today] must be without time of
  /// day.
  Stream<List<ScheduledTask>> streamBacklog(DateTime today) {
    return _tasks.streamChanges().asyncMap((_) => _fetchBacklog(today));
  }

  /// Moves the one-time task with [taskId] from [from] to [to], keeping its
  /// status and priority. Recurring tasks can't be moved day by day, because
  /// their days follow from the pattern and have no stored occurrence there.
  Future<void> moveTask({
    required String taskId,
    required DateTime from,
    required DateTime to,
  }) {
    return _occurrences.updateDate(taskId: taskId, from: from, to: to);
  }

  /// Stores a new task from [draft] authored by the current user and returns
  /// it. A one-time task is scheduled on its start date right away; the days
  /// of a recurring task follow from its pattern.
  Future<Task> createTask(TaskDraft draft) async {
    final TaskDto row = await _tasks.insert(
      title: draft.title,
      description: draft.description,
      priority: draft.priority.name,
      estimatedMinutes: draft.estimatedMinutes,
      typeId: draft.typeId,
      projectId: draft.projectId,
      recurrence: draft.recurrence?.name,
      startDate: draft.startDate,
      assigneeIds: draft.assigneeIds,
    );
    return _toTask(row);
  }

  /// Changes what the task with [taskId] is: its title, description,
  /// priority, estimate, type ([typeId] null for none) and project
  /// ([projectId] null for none). Its schedule stays the same; one-time
  /// tasks are moved with [moveTask]. Only the task's editors may do this.
  Future<void> updateTask({
    required String taskId,
    required String title,
    required String description,
    required Priority priority,
    required int estimatedMinutes,
    required String? typeId,
    required String? projectId,
  }) {
    return _tasks.update(
      taskId,
      title: title,
      description: description,
      priority: priority.name,
      estimatedMinutes: estimatedMinutes,
      typeId: typeId,
      projectId: projectId,
    );
  }

  /// Deletes the task with [taskId] with its days, assignees, subtasks and
  /// comments. Only admins and the task's creator may do this.
  Future<void> deleteTask(String taskId) {
    return _tasks.delete(taskId);
  }

  /// Moves the task with [taskId] to the status with [statusId] on [date]
  /// only, so that other days of a recurring task keep their own status.
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  }) {
    return _occurrences.upsertStatus(
      taskId: taskId,
      date: date,
      statusId: statusId,
    );
  }

  /// Replaces the assignees of the task with [taskId] by [userIds]. Throws a
  /// `RepositoryException` when [userIds] is empty, because every task needs
  /// someone responsible for it.
  Future<void> updateAssignees({
    required String taskId,
    required List<String> userIds,
  }) {
    return _tasks.updateAssignees(taskId, userIds);
  }

  /// Emits the subtasks of the task with [taskId] in the order they were
  /// added, and again whenever one is added or checked off.
  Stream<List<Subtask>> streamSubtasks(String taskId) {
    return _subtasks.streamByTaskId(taskId).map(_toSubtasks);
  }

  /// Adds a step titled [title] to the end of the task with [taskId].
  Future<void> createSubtask({required String taskId, required String title}) {
    return _subtasks.insert(taskId: taskId, title: title);
  }

  /// Checks off the subtask with [subtaskId], or unchecks it when [isDone]
  /// is false.
  Future<void> updateSubtaskDone({
    required String subtaskId,
    required bool isDone,
  }) {
    return _subtasks.update(subtaskId, isDone: isDone);
  }

  /// Emits the comments on the task with [taskId], oldest first, and again
  /// whenever someone comments.
  Stream<List<Comment>> streamComments(String taskId) {
    return _comments.streamByTaskId(taskId).map(_toComments);
  }

  /// Adds a comment with [text] by the current user to the task with
  /// [taskId].
  Future<void> createComment({required String taskId, required String text}) {
    return _comments.insert(taskId: taskId, text: text);
  }

  /// Applies the end-of-day rule (UC-09): moves every unfinished one-time
  /// task scheduled before [today] to [today] and raises its priority one
  /// level per missed day. Recurring tasks are left alone. Safe to call any
  /// number of times. Returns how many tasks were moved.
  Future<int> processOverdueTasks(DateTime today) {
    return _tasks.processOverdue(today);
  }

  /// Loads the stored occurrences from [first] to [last] together with their
  /// tasks and every recurring task that has started by [last], and combines
  /// them into the schedule of each day.
  Future<List<ScheduledTask>> _fetchScheduledTasks(
    DateTime first,
    DateTime last,
  ) async {
    final List<TaskOccurrenceDto> occurrenceRows = await _occurrences
        .searchBetween(first: first, last: last);
    final List<TaskDto> taskRows = await _tasks.searchScheduled(
      taskIds: occurrenceRows.map(_taskIdOf).toSet(),
      lastDay: last,
    );
    return scheduleRange(
      first: dateOnly(first),
      last: dateOnly(last),
      tasks: taskRows.map(_toTask),
      occurrences: occurrenceRows.map(_toOccurrence),
    );
  }

  /// Loads every task and every stored occurrence and picks each task's day
  /// for the backlog. A one-time task has one occurrence; a recurring one has
  /// a row only for days whose status was changed.
  Future<List<ScheduledTask>> _fetchBacklog(DateTime today) async {
    final List<TaskDto> taskRows = await _tasks.listAll();
    final List<TaskOccurrenceDto> occurrenceRows = await _occurrences.listAll();
    return scheduleBacklog(
      tasks: taskRows.map(_toTask),
      occurrences: occurrenceRows.map(_toOccurrence),
      today: dateOnly(today),
    );
  }

  static String _taskIdOf(TaskOccurrenceDto row) => row.taskId;

  static List<TaskStatus> _toStatuses(List<TaskStatusDto> rows) {
    return rows.map(_toStatus).toList();
  }

  static TaskStatus _toStatus(TaskStatusDto row) {
    return TaskStatus(
      id: row.id,
      name: row.name,
      order: row.sortOrder,
      isDone: row.isDone,
      isDefault: row.isDefault,
    );
  }

  static List<TaskType> _toTypes(List<TaskTypeDto> rows) {
    return rows.map(_toType).toList();
  }

  static TaskType _toType(TaskTypeDto row) {
    return TaskType(id: row.id, name: row.name, colorHex: row.colorHex);
  }

  static TaskOccurrence _toOccurrence(TaskOccurrenceDto row) {
    return TaskOccurrence(
      taskId: row.taskId,
      date: row.date,
      statusId: row.statusId,
    );
  }

  static Task _toTask(TaskDto row) {
    final String? recurrence = row.recurrence;
    return Task(
      id: row.id,
      title: row.title,
      description: row.description,
      priority: Priority.values.byName(row.priority),
      estimatedMinutes: row.estimatedMinutes,
      typeId: row.typeId,
      projectId: row.projectId,
      assigneeIds: row.assigneeIds,
      recurrence: recurrence == null
          ? null
          : RecurrenceFrequency.values.byName(recurrence),
      startDate: row.startDate,
      createdById: row.createdBy,
      createdAt: row.createdAt,
      escalation: _toEscalation(row),
    );
  }

  /// Returns the task's last escalation, or null until the end-of-day rule
  /// first moves it, when all three escalation fields are still empty.
  static Escalation? _toEscalation(TaskDto row) {
    final DateTime? escalatedOn = row.escalatedOn;
    final DateTime? fromDate = row.escalatedFromDate;
    final String? fromPriority = row.escalatedFromPriority;
    if (escalatedOn == null || fromDate == null || fromPriority == null) {
      return null;
    }
    return Escalation(
      fromDate: fromDate,
      toDate: escalatedOn,
      previousPriority: Priority.values.byName(fromPriority),
    );
  }

  static List<Subtask> _toSubtasks(List<SubtaskDto> rows) {
    return rows.map(_toSubtask).toList();
  }

  static Subtask _toSubtask(SubtaskDto row) {
    return Subtask(
      id: row.id,
      taskId: row.taskId,
      title: row.title,
      isDone: row.isDone,
    );
  }

  static List<Comment> _toComments(List<CommentDto> rows) {
    return rows.map(_toComment).toList();
  }

  static Comment _toComment(CommentDto row) {
    return Comment(
      id: row.id,
      taskId: row.taskId,
      authorId: row.authorId,
      text: row.text,
      createdAt: row.createdAt,
    );
  }
}
