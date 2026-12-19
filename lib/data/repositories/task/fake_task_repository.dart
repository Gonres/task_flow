import 'dart:async';

import '../../../domain/models/comment.dart';
import '../../../domain/models/default_task_statuses.dart';
import '../../../domain/models/escalation.dart';
import '../../../domain/models/priority.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/subtask.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/task_draft.dart';
import '../../../domain/models/task_occurrence.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/task_type.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/days_between.dart';
import '../../../domain/services/schedule_backlog.dart';
import '../../../domain/services/schedule_day.dart';
import '../../../domain/services/schedule_range.dart';
import '../repository_exception.dart';
import 'task_repository.dart';

/// In-memory implementation for tests and for running the app without
/// Supabase. Tasks are authored by [userId] and lost when the app closes.
/// Every change waits for [delay] to simulate network latency.
class FakeTaskRepository implements TaskRepository {
  new({this.userId = 'user-1', this.delay = Duration.zero});

  final String userId;
  final Duration delay;

  final List<TaskStatus> _statuses = <TaskStatus>[...defaultTaskStatuses];
  final Map<String, Task> _tasks = <String, Task>{};
  final List<TaskOccurrence> _occurrences = <TaskOccurrence>[];
  final List<Subtask> _subtasks = <Subtask>[];
  final List<Comment> _comments = <Comment>[];
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  /// Emits the statuses right away and after every change.
  @override
  Stream<List<TaskStatus>> streamStatuses() {
    return _watch(() => List<TaskStatus>.unmodifiable(_statuses));
  }

  /// The types the `create_tasks` migration seeds, so that the fake offers
  /// the same choices as a new database.
  static const List<TaskType> defaultTypes = <TaskType>[
    TaskType(id: 'bug', name: 'Bug', colorHex: '#C9353A'),
    TaskType(id: 'feature', name: 'Feature', colorHex: '#2B4BEE'),
    TaskType(id: 'operations', name: 'Operations', colorHex: '#23855A'),
    TaskType(id: 'research', name: 'Research', colorHex: '#7A5AF8'),
  ];

  /// Emits [defaultTypes], which the fake never changes.
  @override
  Stream<List<TaskType>> streamTypes() {
    return Stream<List<TaskType>>.value(defaultTypes);
  }

  @override
  Future<TaskStatus> createStatus({
    required String name,
    required int order,
  }) async {
    await _simulateLatency();
    final TaskStatus status = TaskStatus(
      id: 'status-${_nextId++}',
      name: name,
      order: order,
    );
    _statuses
      ..add(status)
      ..sort((TaskStatus a, TaskStatus b) => a.order.compareTo(b.order));
    _changes.add(null);
    return status;
  }

  @override
  Future<void> renameStatus({
    required String statusId,
    required String name,
  }) async {
    await _simulateLatency();
    final int index = _statuses.indexWhere((TaskStatus s) => s.id == statusId);
    if (index >= 0) {
      final TaskStatus old = _statuses[index];
      _statuses[index] = TaskStatus(
        id: old.id,
        name: name,
        order: old.order,
        isDone: old.isDone,
        isDefault: old.isDefault,
      );
      _changes.add(null);
    }
  }

  /// Deletes like the `delete_status` database function does.
  @override
  Future<void> deleteStatus(String statusId) async {
    await _simulateLatency();
    final TaskStatus? status = _statuses
        .where((TaskStatus s) => s.id == statusId)
        .firstOrNull;
    if (status == null) {
      return;
    }
    if (status.isDefault) {
      throw const RepositoryException("Default statuses can't be deleted.");
    }
    _statuses.remove(status);
    final String fallback = _statuses.first.id;
    for (int i = 0; i < _occurrences.length; i++) {
      final TaskOccurrence occurrence = _occurrences[i];
      if (occurrence.statusId == statusId) {
        _occurrences[i] = TaskOccurrence(
          taskId: occurrence.taskId,
          date: occurrence.date,
          statusId: fallback,
        );
      }
    }
    _changes.add(null);
  }

  /// Emits the tasks on [date] right away and after every change. Ignores
  /// the time of day of all dates, like the database's `date` columns.
  @override
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date) {
    return _watch(() => _scheduleDay(date));
  }

  @override
  Stream<List<ScheduledTask>> streamScheduledTasksBetween({
    required DateTime first,
    required DateTime last,
  }) {
    return _watch(() {
      return scheduleRange(
        first: dateOnly(first),
        last: dateOnly(last),
        tasks: _tasks.values,
        occurrences: _occurrences,
      );
    });
  }

  @override
  Stream<List<ScheduledTask>> streamBacklog(DateTime today) {
    return _watch(() {
      return scheduleBacklog(
        tasks: _tasks.values,
        occurrences: _occurrences,
        today: dateOnly(today),
      );
    });
  }

  /// Moves the stored occurrence of a one-time task. Does nothing for
  /// recurring tasks and tasks that aren't on [from].
  @override
  Future<void> moveTask({
    required String taskId,
    required DateTime from,
    required DateTime to,
  }) async {
    await _simulateLatency();
    final int index = _occurrences.indexWhere((TaskOccurrence occurrence) {
      return occurrence.taskId == taskId && occurrence.date == dateOnly(from);
    });
    if (index < 0 || (_tasks[taskId]?.isRecurring ?? true)) {
      return;
    }
    _occurrences[index] = TaskOccurrence(
      taskId: taskId,
      date: dateOnly(to),
      statusId: _occurrences[index].statusId,
    );
    _changes.add(null);
  }

  @override
  Future<Task> createTask(TaskDraft draft) async {
    await _simulateLatency();
    final Task task = Task(
      id: 'task-${_nextId++}',
      title: draft.title,
      description: draft.description,
      priority: draft.priority,
      estimatedMinutes: draft.estimatedMinutes,
      typeId: draft.typeId,
      projectId: draft.projectId,
      assigneeIds: draft.assigneeIds,
      recurrence: draft.recurrence,
      startDate: dateOnly(draft.startDate),
      createdById: userId,
      createdAt: DateTime.now(),
    );
    _tasks[task.id] = task;
    if (!task.isRecurring) {
      _occurrences.add(
        TaskOccurrence(
          taskId: task.id,
          date: task.startDate,
          statusId: defaultTaskStatuses.first.id,
        ),
      );
    }
    _changes.add(null);
    return task;
  }

  @override
  Future<void> updateTask({
    required String taskId,
    required String title,
    required String description,
    required Priority priority,
    required int estimatedMinutes,
    required String? typeId,
    required String? projectId,
  }) async {
    await _simulateLatency();
    final Task? task = _tasks[taskId];
    if (task == null) {
      return;
    }
    _tasks[taskId] = Task(
      id: task.id,
      title: title,
      description: description,
      priority: priority,
      estimatedMinutes: estimatedMinutes,
      typeId: typeId,
      projectId: projectId,
      assigneeIds: task.assigneeIds,
      recurrence: task.recurrence,
      startDate: task.startDate,
      createdById: task.createdById,
      createdAt: task.createdAt,
      escalation: task.escalation,
    );
    _changes.add(null);
  }

  /// Deletes the task and everything that belongs to it, like the
  /// database's cascading foreign keys do.
  @override
  Future<void> deleteTask(String taskId) async {
    await _simulateLatency();
    _tasks.remove(taskId);
    _occurrences.removeWhere((TaskOccurrence o) => o.taskId == taskId);
    _subtasks.removeWhere((Subtask s) => s.taskId == taskId);
    _comments.removeWhere((Comment c) => c.taskId == taskId);
    _changes.add(null);
  }

  /// Replaces the stored occurrence on [date], or stores the first one for
  /// that day of a recurring task.
  @override
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  }) async {
    await _simulateLatency();
    _occurrences.removeWhere((TaskOccurrence occurrence) {
      return occurrence.taskId == taskId && occurrence.date == dateOnly(date);
    });
    _occurrences.add(
      TaskOccurrence(taskId: taskId, date: dateOnly(date), statusId: statusId),
    );
    _changes.add(null);
  }

  @override
  Future<void> updateAssignees({
    required String taskId,
    required List<String> userIds,
  }) async {
    await _simulateLatency();
    if (userIds.isEmpty) {
      throw const RepositoryException('A task needs at least one assignee.');
    }
    final Task? task = _tasks[taskId];
    if (task != null) {
      _tasks[taskId] = _withAssignees(task, userIds);
      _changes.add(null);
    }
  }

  /// Emits the subtasks of the task right away and after every change.
  @override
  Stream<List<Subtask>> streamSubtasks(String taskId) {
    return _watch(() => _subtasksOf(taskId));
  }

  @override
  Future<void> createSubtask({
    required String taskId,
    required String title,
  }) async {
    await _simulateLatency();
    _subtasks.add(
      Subtask(id: 'subtask-${_nextId++}', taskId: taskId, title: title),
    );
    _changes.add(null);
  }

  @override
  Future<void> updateSubtaskDone({
    required String subtaskId,
    required bool isDone,
  }) async {
    await _simulateLatency();
    final int index = _subtasks.indexWhere((Subtask s) => s.id == subtaskId);
    if (index >= 0) {
      final Subtask old = _subtasks[index];
      _subtasks[index] = Subtask(
        id: old.id,
        taskId: old.taskId,
        title: old.title,
        isDone: isDone,
      );
      _changes.add(null);
    }
  }

  /// Emits the comments on the task right away and after every change.
  @override
  Stream<List<Comment>> streamComments(String taskId) {
    return _watch(() => _commentsOn(taskId));
  }

  @override
  Future<void> createComment({
    required String taskId,
    required String text,
  }) async {
    await _simulateLatency();
    _comments.add(
      Comment(
        id: 'comment-${_nextId++}',
        taskId: taskId,
        authorId: userId,
        text: text,
        createdAt: DateTime.now(),
      ),
    );
    _changes.add(null);
  }

  /// Moves overdue one-time tasks like the `process_overdue_tasks` database
  /// function does.
  @override
  Future<int> processOverdueTasks(DateTime today) async {
    await _simulateLatency();
    final DateTime day = dateOnly(today);
    int moved = 0;
    for (int i = 0; i < _occurrences.length; i++) {
      final TaskOccurrence occurrence = _occurrences[i];
      final Task? task = _tasks[occurrence.taskId];
      if (task == null ||
          task.isRecurring ||
          !occurrence.date.isBefore(day) ||
          _isDone(occurrence.statusId)) {
        continue;
      }
      final int missedDays = daysBetween(occurrence.date, day);
      _tasks[task.id] = _escalated(task, occurrence.date, day, missedDays);
      _occurrences[i] = TaskOccurrence(
        taskId: task.id,
        date: day,
        statusId: occurrence.statusId,
      );
      moved++;
    }
    if (moved > 0) {
      _changes.add(null);
    }
    return moved;
  }

  bool _isDone(String statusId) {
    return _statuses.any((TaskStatus s) => s.id == statusId && s.isDone);
  }

  /// [task] moved from [from] to [to] with its priority raised by
  /// [missedDays] levels.
  static Task _escalated(
    Task task,
    DateTime from,
    DateTime to,
    int missedDays,
  ) {
    return Task(
      id: task.id,
      title: task.title,
      description: task.description,
      priority: task.priority.escalatedBy(missedDays),
      estimatedMinutes: task.estimatedMinutes,
      typeId: task.typeId,
      projectId: task.projectId,
      assigneeIds: task.assigneeIds,
      recurrence: task.recurrence,
      startDate: task.startDate,
      createdById: task.createdById,
      createdAt: task.createdAt,
      escalation: Escalation(
        fromDate: from,
        toDate: to,
        previousPriority: task.priority,
      ),
    );
  }

  /// Returns a stream that emits [read] right away and after every change.
  /// Subscribes to changes before the first emission, so that no change can
  /// slip in between and get lost.
  Stream<T> _watch<T>(T Function() read) {
    StreamSubscription<void>? subscription;
    late final StreamController<T> controller;
    controller = StreamController<T>(
      onListen: () {
        subscription = _changes.stream.listen((_) => controller.add(read()));
        controller.add(read());
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  /// Waits for [delay]. Skips waiting entirely when it's zero, so that tests
  /// can change data before their fake clock starts running.
  Future<void> _simulateLatency() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
  }

  List<Subtask> _subtasksOf(String taskId) {
    return _subtasks.where((Subtask s) => s.taskId == taskId).toList();
  }

  List<Comment> _commentsOn(String taskId) {
    return _comments.where((Comment c) => c.taskId == taskId).toList();
  }

  static Task _withAssignees(Task task, List<String> assigneeIds) {
    return Task(
      id: task.id,
      title: task.title,
      description: task.description,
      priority: task.priority,
      estimatedMinutes: task.estimatedMinutes,
      typeId: task.typeId,
      projectId: task.projectId,
      assigneeIds: assigneeIds,
      recurrence: task.recurrence,
      startDate: task.startDate,
      createdById: task.createdById,
      createdAt: task.createdAt,
      escalation: task.escalation,
    );
  }

  List<ScheduledTask> _scheduleDay(DateTime date) {
    return scheduleDay(
      date: dateOnly(date),
      tasks: _tasks.values,
      occurrences: _occurrences,
    );
  }
}
