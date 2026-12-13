import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/comment.dart';
import '../../domain/models/escalation.dart';
import '../../domain/models/priority.dart';
import '../../domain/models/recurrence_frequency.dart';
import '../../domain/models/scheduled_task.dart';
import '../../domain/models/subtask.dart';
import '../../domain/models/task.dart';
import '../../domain/models/task_draft.dart';
import '../../domain/models/task_occurrence.dart';
import '../../domain/models/task_status.dart';
import '../../domain/models/task_type.dart';
import '../../domain/services/schedule_backlog.dart';
import '../../domain/services/schedule_range.dart';
import 'repository_exception.dart';
import 'task_repository.dart';
import 'translate_supabase_errors.dart';

/// Stores tasks in the Supabase tables of the `create_tasks` migration.
/// Row-level security decides what the signed-in user may change; rejected
/// changes surface as `RepositoryException`s.
class SupabaseTaskRepository implements TaskRepository {
  new({required this._client});

  final SupabaseClient _client;

  /// Counter that keeps realtime channel names unique, because Supabase
  /// reuses a channel whose name is already open.
  int _channelCount = 0;

  static const String _taskColumns = '*, task_assignees(user_id)';

  @override
  Stream<List<TaskStatus>> streamStatuses() {
    return translateSupabaseStreamErrors(
      _client
          .from('task_statuses')
          .stream(primaryKey: <String>['id'])
          .order('sort_order', ascending: true)
          .map(
            (List<Map<String, dynamic>> rows) => rows.map(_toStatus).toList(),
          ),
    );
  }

  @override
  Stream<List<TaskType>> streamTypes() {
    return translateSupabaseStreamErrors(
      _client
          .from('task_types')
          .stream(primaryKey: <String>['id'])
          .order('name', ascending: true)
          .map((List<Map<String, dynamic>> rows) => rows.map(_toType).toList()),
    );
  }

  @override
  Future<TaskStatus> createStatus({
    required String name,
    required int order,
  }) async {
    final Map<String, dynamic> row = await translateSupabaseErrors(() {
      return _client
          .from('task_statuses')
          .insert(<String, Object>{'name': name, 'sort_order': order})
          .select()
          .single();
    });
    return _toStatus(row);
  }

  @override
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date) {
    return streamScheduledTasksBetween(first: date, last: date);
  }

  @override
  Future<void> renameStatus({
    required String statusId,
    required String name,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from('task_statuses')
          .update(<String, Object>{'name': name})
          .eq('id', statusId);
    });
  }

  /// Calls the `delete_status` database function, which moves the status's
  /// tasks to the first status before deleting it.
  @override
  Future<void> deleteStatus(String statusId) async {
    await translateSupabaseErrors(() {
      return _client.rpc<void>(
        'delete_status',
        params: <String, Object>{'p_status_id': statusId},
      );
    });
  }

  /// Reloads the range whenever a task, assignee or occurrence changes
  /// anywhere, because a change to a recurring task can affect any day.
  @override
  Stream<List<ScheduledTask>> streamScheduledTasksBetween({
    required DateTime first,
    required DateTime last,
  }) {
    return _reloadOnTaskChanges(() => _fetchScheduledTasks(first, last));
  }

  /// Loads all tasks with all their stored occurrences and keeps one day per
  /// task. Reloads whenever any task, assignee or occurrence changes.
  @override
  Stream<List<ScheduledTask>> streamBacklog(DateTime today) {
    return _reloadOnTaskChanges(() => _fetchBacklog(today));
  }

  /// Calls the `create_task` database function, which stores the task, its
  /// assignees and a one-time task's occurrence in a single transaction.
  @override
  Future<Task> createTask(TaskDraft draft) async {
    final Map<String, dynamic> row = await translateSupabaseErrors(() {
      return _client.rpc<Map<String, dynamic>>(
        'create_task',
        params: <String, Object?>{
          'p_title': draft.title,
          'p_description': draft.description,
          'p_priority': draft.priority.name,
          'p_estimated_minutes': draft.estimatedMinutes,
          'p_type_id': draft.typeId,
          'p_project_id': draft.projectId,
          'p_recurrence': draft.recurrence?.name,
          'p_start_date': _formatDate(draft.startDate),
          'p_assignee_ids': draft.assigneeIds,
        },
      );
    });
    return _toTask(row, assigneeIds: draft.assigneeIds);
  }

  /// Updates the editable columns. Row-level security lets only the task's
  /// editors do it and silently skips the row for others, so an empty
  /// result is reported as missing permission.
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
    await translateSupabaseErrors(() {
      return _client
          .from('tasks')
          .update(<String, Object?>{
            'title': title,
            'description': description,
            'priority': priority.name,
            'estimated_minutes': estimatedMinutes,
            'type_id': typeId,
            'project_id': projectId,
          })
          .eq('id', taskId)
          .select('id');
    }).then(_requireChangedRow);
  }

  /// Deletes the task row; the database's cascading foreign keys remove its
  /// days, assignees, subtasks and comments with it. Reports missing
  /// permission when row-level security skipped the row.
  @override
  Future<void> deleteTask(String taskId) async {
    await translateSupabaseErrors(() {
      return _client.from('tasks').delete().eq('id', taskId).select('id');
    }).then(_requireChangedRow);
  }

  /// Throws when [rows] is empty, which is how row-level security answers a
  /// change the user isn't allowed to make.
  static void _requireChangedRow(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      throw const RepositoryException(
        "You don't have permission to change this task.",
      );
    }
  }

  /// Inserts the occurrence on [date] or updates it when it already exists,
  /// so that the first status change of a recurring day stores that day.
  @override
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  }) async {
    await translateSupabaseErrors(() {
      return _client.from('task_occurrences').upsert(<String, Object>{
        'task_id': taskId,
        'date': _formatDate(date),
        'status_id': statusId,
      }, onConflict: 'task_id,date');
    });
  }

  /// Calls the `set_task_assignees` database function, which swaps the
  /// assignees in one transaction and refuses an empty list.
  @override
  Future<void> updateAssignees({
    required String taskId,
    required List<String> userIds,
  }) async {
    await translateSupabaseErrors(() {
      return _client.rpc<void>(
        'set_task_assignees',
        params: <String, Object>{'p_task_id': taskId, 'p_user_ids': userIds},
      );
    });
  }

  @override
  Stream<List<Subtask>> streamSubtasks(String taskId) {
    return translateSupabaseStreamErrors(
      _client
          .from('subtasks')
          .stream(primaryKey: <String>['id'])
          .eq('task_id', taskId)
          .order('created_at', ascending: true)
          .map((List<Map<String, dynamic>> rows) {
            return rows.map(_toSubtask).toList();
          }),
    );
  }

  @override
  Future<void> createSubtask({
    required String taskId,
    required String title,
  }) async {
    await translateSupabaseErrors(() {
      return _client.from('subtasks').insert(<String, Object>{
        'task_id': taskId,
        'title': title,
      });
    });
  }

  @override
  Future<void> updateSubtaskDone({
    required String subtaskId,
    required bool isDone,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from('subtasks')
          .update(<String, Object>{'is_done': isDone})
          .eq('id', subtaskId);
    });
  }

  @override
  Stream<List<Comment>> streamComments(String taskId) {
    return translateSupabaseStreamErrors(
      _client
          .from('comments')
          .stream(primaryKey: <String>['id'])
          .eq('task_id', taskId)
          .order('created_at', ascending: true)
          .map((List<Map<String, dynamic>> rows) {
            return rows.map(_toComment).toList();
          }),
    );
  }

  /// Inserts the comment; the database fills in the author from the
  /// signed-in user, so nobody can comment in someone else's name.
  @override
  Future<void> createComment({
    required String taskId,
    required String text,
  }) async {
    await translateSupabaseErrors(() {
      return _client.from('comments').insert(<String, Object>{
        'task_id': taskId,
        'text': text,
      });
    });
  }

  /// Calls the `process_overdue_tasks` database function, which moves the
  /// tasks of the whole team in one transaction.
  @override
  Future<int> processOverdueTasks(DateTime today) {
    return translateSupabaseErrors(() {
      return _client.rpc<int>(
        'process_overdue_tasks',
        params: <String, Object>{'p_today': _formatDate(today)},
      );
    });
  }

  /// Moves the one-time task's stored occurrence. Recurring tasks have no
  /// stored occurrence on days nobody touched, so they're refused here too.
  @override
  Future<void> moveTask({
    required String taskId,
    required DateTime from,
    required DateTime to,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from('task_occurrences')
          .update(<String, Object>{'date': _formatDate(to)})
          .eq('task_id', taskId)
          .eq('date', _formatDate(from));
    });
  }

  /// Emits the result of [fetch] once, then again whenever a row of the task
  /// tables changes. Closes the realtime channel when the listener cancels.
  Stream<T> _reloadOnTaskChanges<T>(Future<T> Function() fetch) async* {
    final StreamController<void> changes = StreamController<void>();
    final RealtimeChannel channel = _subscribeToTaskChanges(changes);
    try {
      yield await fetch();
      await for (final void _ in changes.stream) {
        yield await fetch();
      }
    } finally {
      await _client.removeChannel(channel);
      await changes.close();
    }
  }

  /// Loads every task with its assignees and stored occurrences and picks
  /// each task's day for the backlog. A one-time task has one occurrence;
  /// a recurring one has a row only for days whose status was changed.
  Future<List<ScheduledTask>> _fetchBacklog(DateTime today) async {
    final List<Map<String, dynamic>> rows = await translateSupabaseErrors(() {
      return _client
          .from('tasks')
          .select('$_taskColumns, task_occurrences(task_id, date, status_id)');
    });
    final List<TaskOccurrence> occurrences = <TaskOccurrence>[
      for (final Map<String, dynamic> row in rows)
        for (final dynamic occurrence
            in row['task_occurrences'] as List<dynamic>)
          _toOccurrence(occurrence as Map<String, dynamic>),
    ];
    return scheduleBacklog(
      tasks: rows.map(_toTaskWithAssignees),
      occurrences: occurrences,
      today: DateTime(today.year, today.month, today.day),
    );
  }

  /// Opens a realtime channel that adds an event to [changes] whenever a
  /// row of the task tables changes.
  RealtimeChannel _subscribeToTaskChanges(StreamController<void> changes) {
    RealtimeChannel channel = _client.channel(
      'scheduled-tasks-${_channelCount++}',
    );
    for (final String table in <String>[
      'tasks',
      'task_assignees',
      'task_occurrences',
    ]) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (PostgresChangePayload _) => changes.add(null),
      );
    }
    return channel.subscribe();
  }

  /// Loads the stored occurrences from [first] to [last] together with their
  /// tasks and every recurring task that has started by [last], and combines
  /// them into the schedule of each day.
  Future<List<ScheduledTask>> _fetchScheduledTasks(
    DateTime first,
    DateTime last,
  ) async {
    final String lastDay = _formatDate(last);
    final List<Map<String, dynamic>> occurrenceRows =
        await translateSupabaseErrors(() {
          return _client
              .from('task_occurrences')
              .select('task_id, date, status_id')
              .gte('date', _formatDate(first))
              .lte('date', lastDay);
        });
    final List<TaskOccurrence> occurrences = occurrenceRows
        .map(_toOccurrence)
        .toList();
    final List<Map<String, dynamic>> taskRows = await translateSupabaseErrors(
      () {
        return _client
            .from('tasks')
            .select(_taskColumns)
            .or(_scheduledTasksFilter(lastDay, occurrences));
      },
    );
    return scheduleRange(
      first: DateTime(first.year, first.month, first.day),
      last: DateTime(last.year, last.month, last.day),
      tasks: taskRows.map(_toTaskWithAssignees),
      occurrences: occurrences,
    );
  }

  /// PostgREST filter for the tasks of [occurrences] plus every recurring
  /// task that starts on or before [day], the last day of the range.
  static String _scheduledTasksFilter(
    String day,
    List<TaskOccurrence> occurrences,
  ) {
    final String recurring = 'and(recurrence.not.is.null,start_date.lte.$day)';
    if (occurrences.isEmpty) {
      return recurring;
    }
    final String ids = occurrences
        .map((TaskOccurrence occurrence) => occurrence.taskId)
        .toSet()
        .join(',');
    return 'id.in.($ids),$recurring';
  }

  /// Formats [date] as `YYYY-MM-DD`, the format of Postgres `date` columns.
  static String _formatDate(DateTime date) {
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-$month-$day';
  }

  static Subtask _toSubtask(Map<String, dynamic> row) {
    return Subtask(
      id: row['id'] as String,
      taskId: row['task_id'] as String,
      title: row['title'] as String,
      isDone: row['is_done'] as bool,
    );
  }

  static Comment _toComment(Map<String, dynamic> row) {
    return Comment(
      id: row['id'] as String,
      taskId: row['task_id'] as String,
      authorId: row['author_id'] as String,
      text: row['text'] as String,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );
  }

  static TaskType _toType(Map<String, dynamic> row) {
    return TaskType(
      id: row['id'] as String,
      name: row['name'] as String,
      colorHex: row['color_hex'] as String,
    );
  }

  static TaskStatus _toStatus(Map<String, dynamic> row) {
    return TaskStatus(
      id: row['id'] as String,
      name: row['name'] as String,
      order: row['sort_order'] as int,
      isDone: row['is_done'] as bool,
      isDefault: row['is_default'] as bool,
    );
  }

  /// Parses an occurrence row. `date` columns arrive as `YYYY-MM-DD`, which
  /// parses to local midnight like the app's other dates.
  static TaskOccurrence _toOccurrence(Map<String, dynamic> row) {
    return TaskOccurrence(
      taskId: row['task_id'] as String,
      date: DateTime.parse(row['date'] as String),
      statusId: row['status_id'] as String,
    );
  }

  /// Parses a task row that embeds its `task_assignees` rows.
  static Task _toTaskWithAssignees(Map<String, dynamic> row) {
    final List<String> assigneeIds = (row['task_assignees'] as List<dynamic>)
        .map((dynamic assignee) {
          return (assignee as Map<String, dynamic>)['user_id'] as String;
        })
        .toList();
    return _toTask(row, assigneeIds: assigneeIds);
  }

  /// Parses a task row; [assigneeIds] come from a separate table.
  static Task _toTask(
    Map<String, dynamic> row, {
    required List<String> assigneeIds,
  }) {
    final String? recurrence = row['recurrence'] as String?;
    return Task(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['description'] as String,
      priority: Priority.values.byName(row['priority'] as String),
      estimatedMinutes: row['estimated_minutes'] as int,
      typeId: row['type_id'] as String?,
      projectId: row['project_id'] as String?,
      assigneeIds: assigneeIds,
      recurrence: recurrence == null
          ? null
          : RecurrenceFrequency.values.byName(recurrence),
      startDate: DateTime.parse(row['start_date'] as String),
      createdById: row['created_by'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      escalation: _toEscalation(row),
    );
  }

  /// Parses the escalation columns of a task row, which are all null until
  /// the end-of-day rule first moves the task.
  static Escalation? _toEscalation(Map<String, dynamic> row) {
    final String? escalatedOn = row['escalated_on'] as String?;
    final String? fromDate = row['escalated_from_date'] as String?;
    final String? fromPriority = row['escalated_from_priority'] as String?;
    if (escalatedOn == null || fromDate == null || fromPriority == null) {
      return null;
    }
    return Escalation(
      fromDate: DateTime.parse(fromDate),
      toDate: DateTime.parse(escalatedOn),
      previousPriority: Priority.values.byName(fromPriority),
    );
  }
}
