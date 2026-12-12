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
import '../../domain/services/schedule_day.dart';
import 'task_exception.dart';
import 'task_repository.dart';

/// Stores tasks in the Supabase tables of the `create_tasks` migration.
/// Row-level security decides what the signed-in user may change; rejected
/// changes surface as `TaskException`s.
class SupabaseTaskRepository implements TaskRepository {
  new({required this._client});

  final SupabaseClient _client;

  /// Counter that keeps realtime channel names unique, because Supabase
  /// reuses a channel whose name is already open.
  int _channelCount = 0;

  static const String _taskColumns = '*, task_assignees(user_id)';

  @override
  Stream<List<TaskStatus>> streamStatuses() {
    return _client
        .from('task_statuses')
        .stream(primaryKey: <String>['id'])
        .order('sort_order', ascending: true)
        .map((List<Map<String, dynamic>> rows) => rows.map(_toStatus).toList());
  }

  @override
  Future<TaskStatus> createStatus({
    required String name,
    required int order,
  }) async {
    final Map<String, dynamic> row = await _translateErrors(() {
      return _client
          .from('task_statuses')
          .insert(<String, Object>{'name': name, 'sort_order': order})
          .select()
          .single();
    });
    return _toStatus(row);
  }

  /// Loads the day once, then reloads it whenever a task, assignee or
  /// occurrence changes anywhere, because a change to a recurring task can
  /// affect any day. Closes the realtime channel when the listener cancels.
  @override
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date) async* {
    final StreamController<void> changes = StreamController<void>();
    final RealtimeChannel channel = _subscribeToTaskChanges(changes);
    try {
      yield await _fetchScheduledTasks(date);
      await for (final void _ in changes.stream) {
        yield await _fetchScheduledTasks(date);
      }
    } finally {
      await _client.removeChannel(channel);
      await changes.close();
    }
  }

  /// Calls the `create_task` database function, which stores the task, its
  /// assignees and a one-time task's occurrence in a single transaction.
  @override
  Future<Task> createTask(TaskDraft draft) async {
    final Map<String, dynamic> row = await _translateErrors(() {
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

  /// Inserts the occurrence on [date] or updates it when it already exists,
  /// so that the first status change of a recurring day stores that day.
  @override
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  }) async {
    await _translateErrors(() {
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
    await _translateErrors(() {
      return _client.rpc<void>(
        'set_task_assignees',
        params: <String, Object>{'p_task_id': taskId, 'p_user_ids': userIds},
      );
    });
  }

  @override
  Stream<List<Subtask>> streamSubtasks(String taskId) {
    return _client
        .from('subtasks')
        .stream(primaryKey: <String>['id'])
        .eq('task_id', taskId)
        .order('created_at', ascending: true)
        .map((List<Map<String, dynamic>> rows) {
          return rows.map(_toSubtask).toList();
        });
  }

  @override
  Future<void> createSubtask({
    required String taskId,
    required String title,
  }) async {
    await _translateErrors(() {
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
    await _translateErrors(() {
      return _client
          .from('subtasks')
          .update(<String, Object>{'is_done': isDone})
          .eq('id', subtaskId);
    });
  }

  @override
  Stream<List<Comment>> streamComments(String taskId) {
    return _client
        .from('comments')
        .stream(primaryKey: <String>['id'])
        .eq('task_id', taskId)
        .order('created_at', ascending: true)
        .map((List<Map<String, dynamic>> rows) {
          return rows.map(_toComment).toList();
        });
  }

  /// Inserts the comment; the database fills in the author from the
  /// signed-in user, so nobody can comment in someone else's name.
  @override
  Future<void> createComment({
    required String taskId,
    required String text,
  }) async {
    await _translateErrors(() {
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
    return _translateErrors(() {
      return _client.rpc<int>(
        'process_overdue_tasks',
        params: <String, Object>{'p_today': _formatDate(today)},
      );
    });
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

  /// Loads the stored occurrences on [date] together with their tasks and
  /// every recurring task that has started by then, and combines them into
  /// the day's schedule.
  Future<List<ScheduledTask>> _fetchScheduledTasks(DateTime date) async {
    final String day = _formatDate(date);
    final List<Map<String, dynamic>> occurrenceRows = await _translateErrors(
      () {
        return _client
            .from('task_occurrences')
            .select('task_id, date, status_id')
            .eq('date', day);
      },
    );
    final List<TaskOccurrence> occurrences = occurrenceRows
        .map(_toOccurrence)
        .toList();
    final List<Map<String, dynamic>> taskRows = await _translateErrors(() {
      return _client
          .from('tasks')
          .select(_taskColumns)
          .or(_scheduledTasksFilter(day, occurrences));
    });
    return scheduleDay(
      date: date,
      tasks: taskRows.map(_toTaskWithAssignees),
      occurrences: occurrences,
    );
  }

  /// PostgREST filter for the tasks of [occurrences] plus every recurring
  /// task that starts on or before [day].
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
        .join(',');
    return 'id.in.($ids),$recurring';
  }

  /// Runs [request] and turns Supabase failures into `TaskException`s with
  /// messages that are safe to show.
  static Future<T> _translateErrors<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (exception) {
      throw TaskException(_messageForCode(exception.code));
    } on Exception {
      throw const TaskException(_offlineMessage);
    }
  }

  static const String _offlineMessage =
      "Can't reach the server. Check your connection and try again.";

  /// Returns a user-facing message for the Postgres error [code].
  static String _messageForCode(String? code) {
    switch (code) {
      case '42501':
        return "You don't have permission to change this task.";
      case '23503':
        return 'The project, type or member no longer exists.';
      case '23514':
        return 'Some task details are invalid.';
      default:
        return 'The task could not be saved. Please try again.';
    }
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
