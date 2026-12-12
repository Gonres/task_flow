import 'dart:async';

import '../../domain/models/default_task_statuses.dart';
import '../../domain/models/scheduled_task.dart';
import '../../domain/models/task.dart';
import '../../domain/models/task_draft.dart';
import '../../domain/models/task_occurrence.dart';
import '../../domain/models/task_status.dart';
import '../../domain/services/schedule_day.dart';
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
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  /// Emits the statuses right away and after every change.
  @override
  Stream<List<TaskStatus>> streamStatuses() async* {
    yield List<TaskStatus>.unmodifiable(_statuses);
    await for (final void _ in _changes.stream) {
      yield List<TaskStatus>.unmodifiable(_statuses);
    }
  }

  @override
  Future<TaskStatus> createStatus({
    required String name,
    required int order,
  }) async {
    await Future<void>.delayed(delay);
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

  /// Emits the tasks on [date] right away and after every change.
  @override
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date) async* {
    yield _scheduleDay(date);
    await for (final void _ in _changes.stream) {
      yield _scheduleDay(date);
    }
  }

  @override
  Future<Task> createTask(TaskDraft draft) async {
    await Future<void>.delayed(delay);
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
      startDate: draft.startDate,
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

  /// Replaces the stored occurrence on [date], or stores the first one for
  /// that day of a recurring task.
  @override
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  }) async {
    await Future<void>.delayed(delay);
    _occurrences.removeWhere((TaskOccurrence occurrence) {
      return occurrence.taskId == taskId && occurrence.date == date;
    });
    _occurrences.add(
      TaskOccurrence(taskId: taskId, date: date, statusId: statusId),
    );
    _changes.add(null);
  }

  List<ScheduledTask> _scheduleDay(DateTime date) {
    return scheduleDay(
      date: date,
      tasks: _tasks.values,
      occurrences: _occurrences,
    );
  }
}
