import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/dao/comment/comment_dao.dart';
import 'package:task_flow/data/dao/subtask/subtask_dao.dart';
import 'package:task_flow/data/dao/task/task_dao.dart';
import 'package:task_flow/data/dao/task_occurrence/task_occurrence_dao.dart';
import 'package:task_flow/data/dao/task_status/task_status_dao.dart';
import 'package:task_flow/data/dao/task_type/task_type_dao.dart';
import 'package:task_flow/data/dto/task_dto.dart';
import 'package:task_flow/data/dto/task_occurrence_dto.dart';
import 'package:task_flow/data/repositories/task/task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';

void main() {
  final DateTime day = DateTime(2026, 12, 19);

  test('schedules stored rows and reloads on every change', () async {
    final _MemoryTaskDao tasks = _MemoryTaskDao(<TaskDto>[_task('t1', day)]);
    final TaskRepository repository = _repository(
      tasks: tasks,
      occurrences: _MemoryTaskOccurrenceDao(<TaskOccurrenceDto>[
        TaskOccurrenceDto(taskId: 't1', date: day, statusId: 'todo'),
      ]),
    );
    final StreamIterator<List<ScheduledTask>> emissions =
        StreamIterator<List<ScheduledTask>>(
          repository.streamScheduledTasks(day),
        );

    expect(await emissions.moveNext(), isTrue);
    expect(emissions.current.single.task.priority, Priority.high);
    expect(emissions.current.single.task.escalation?.fromDate, day);

    tasks.changes.add(null);
    expect(await emissions.moveNext(), isTrue);
    expect(emissions.current, hasLength(1));
    await emissions.cancel();
  });

  test('builds the backlog from all tasks and occurrences', () async {
    final TaskRepository repository = _repository(
      tasks: _MemoryTaskDao(<TaskDto>[_task('t1', day)]),
      occurrences: _MemoryTaskOccurrenceDao(<TaskOccurrenceDto>[
        TaskOccurrenceDto(taskId: 't1', date: day, statusId: 'todo'),
      ]),
    );

    final List<ScheduledTask> backlog = await repository
        .streamBacklog(day)
        .first;

    expect(backlog.single.task.title, 'Write report');
    expect(backlog.single.task.assigneeIds, <String>['user-1']);
  });
}

TaskRepository _repository({
  required _MemoryTaskDao tasks,
  required _MemoryTaskOccurrenceDao occurrences,
}) {
  return TaskRepository(
    statuses: _UnusedStatusDao(),
    types: _UnusedTypeDao(),
    tasks: tasks,
    occurrences: occurrences,
    subtasks: _UnusedSubtaskDao(),
    comments: _UnusedCommentDao(),
  );
}

/// A one-time task row on [day] that was escalated from [day] once.
TaskDto _task(String id, DateTime day) {
  return TaskDto(
    id: id,
    title: 'Write report',
    description: '',
    priority: 'high',
    estimatedMinutes: 30,
    typeId: null,
    projectId: null,
    assigneeIds: const <String>['user-1'],
    recurrence: null,
    startDate: day,
    createdBy: 'user-1',
    createdAt: day,
    escalatedOn: day,
    escalatedFromDate: day,
    escalatedFromPriority: 'medium',
  );
}

/// Serves fixed task rows and lets the test signal a change.
class _MemoryTaskDao implements TaskDao {
  _MemoryTaskDao(this._rows);

  final List<TaskDto> _rows;

  /// Starts with one event, like a real DAO emits right away, and buffers
  /// later ones until the repository listens.
  final StreamController<void> changes = StreamController<void>()..add(null);

  @override
  Stream<void> streamChanges() => changes.stream;

  @override
  Future<List<TaskDto>> listAll() async => _rows;

  @override
  Future<List<TaskDto>> searchScheduled({
    required Set<String> taskIds,
    required DateTime lastDay,
  }) async {
    return _rows.where((TaskDto row) => taskIds.contains(row.id)).toList();
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Serves fixed occurrence rows.
class _MemoryTaskOccurrenceDao implements TaskOccurrenceDao {
  _MemoryTaskOccurrenceDao(this._rows);

  final List<TaskOccurrenceDto> _rows;

  @override
  Future<List<TaskOccurrenceDto>> listAll() async => _rows;

  @override
  Future<List<TaskOccurrenceDto>> searchBetween({
    required DateTime first,
    required DateTime last,
  }) async {
    return _rows;
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the status DAO, which these tests never call.
class _UnusedStatusDao implements TaskStatusDao {
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the type DAO, which these tests never call.
class _UnusedTypeDao implements TaskTypeDao {
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the subtask DAO, which these tests never call.
class _UnusedSubtaskDao implements SubtaskDao {
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the comment DAO, which these tests never call.
class _UnusedCommentDao implements CommentDao {
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
