import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/task_dto.dart';
import '../../repositories/repository_exception.dart';
import '../../repositories/translate_supabase_errors.dart';
import '../_format_postgres_date.dart';
import 'task_dao.dart';

/// Accesses the `tasks` and `task_assignees` tables of the `create_tasks`
/// migration. Row-level security decides what the signed-in user may
/// change; rejected changes surface as `RepositoryException`s.
class SupabaseTaskDao implements TaskDao {
  new({required this._client});

  static const String _table = 'tasks';
  static const String _columns = '*, task_assignees(user_id)';

  final SupabaseClient _client;

  /// Counter that keeps realtime channel names unique, because Supabase
  /// reuses a channel whose name is already open.
  int _channelCount = 0;

  /// Opens a realtime channel on listen, before the first event, so that no
  /// change slips in between, and closes it when the listener cancels.
  @override
  Stream<void> streamChanges() async* {
    final StreamController<void> changes = StreamController<void>();
    final RealtimeChannel channel = _subscribeToChanges(changes);
    try {
      yield null;
      yield* changes.stream;
    } finally {
      await _client.removeChannel(channel);
      await changes.close();
    }
  }

  @override
  Future<List<TaskDto>> listAll() async {
    final List<Map<String, dynamic>> rows = await translateSupabaseErrors(() {
      return _client.from(_table).select(_columns);
    });
    return rows.map(_toDtoWithAssignees).toList();
  }

  @override
  Future<List<TaskDto>> searchScheduled({
    required Set<String> taskIds,
    required DateTime lastDay,
  }) async {
    final List<Map<String, dynamic>> rows = await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .select(_columns)
          .or(_scheduledFilter(taskIds, formatPostgresDate(lastDay)));
    });
    return rows.map(_toDtoWithAssignees).toList();
  }

  /// Calls the `create_task` database function, which stores the task, its
  /// assignees and a one-time task's occurrence in a single transaction.
  @override
  Future<TaskDto> insert({
    required String title,
    required String description,
    required String priority,
    required int estimatedMinutes,
    required String? typeId,
    required String? projectId,
    required String? recurrence,
    required DateTime startDate,
    required List<String> assigneeIds,
  }) async {
    final Map<String, dynamic> row = await translateSupabaseErrors(() {
      return _client.rpc<Map<String, dynamic>>(
        'create_task',
        params: <String, Object?>{
          'p_title': title,
          'p_description': description,
          'p_priority': priority,
          'p_estimated_minutes': estimatedMinutes,
          'p_type_id': typeId,
          'p_project_id': projectId,
          'p_recurrence': recurrence,
          'p_start_date': formatPostgresDate(startDate),
          'p_assignee_ids': assigneeIds,
        },
      );
    });
    return _toDto(row, assigneeIds: assigneeIds);
  }

  /// Updates the editable columns. Row-level security lets only the task's
  /// editors do it and silently skips the row for others, so an empty
  /// result is reported as missing permission.
  @override
  Future<void> update(
    String id, {
    required String title,
    required String description,
    required String priority,
    required int estimatedMinutes,
    required String? typeId,
    required String? projectId,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .update(<String, Object?>{
            'title': title,
            'description': description,
            'priority': priority,
            'estimated_minutes': estimatedMinutes,
            'type_id': typeId,
            'project_id': projectId,
          })
          .eq('id', id)
          .select('id');
    }).then(_requireChangedRow);
  }

  /// Deletes the task row; the database's cascading foreign keys remove its
  /// days, assignees, subtasks and comments with it. Reports missing
  /// permission when row-level security skipped the row.
  @override
  Future<void> delete(String id) async {
    await translateSupabaseErrors(() {
      return _client.from(_table).delete().eq('id', id).select('id');
    }).then(_requireChangedRow);
  }

  /// Calls the `set_task_assignees` database function, which swaps the
  /// assignees in one transaction and refuses an empty list.
  @override
  Future<void> updateAssignees(String id, List<String> userIds) async {
    await translateSupabaseErrors(() {
      return _client.rpc<void>(
        'set_task_assignees',
        params: <String, Object>{'p_task_id': id, 'p_user_ids': userIds},
      );
    });
  }

  /// Calls the `process_overdue_tasks` database function, which moves the
  /// tasks of the whole team in one transaction.
  @override
  Future<int> processOverdue(DateTime today) {
    return translateSupabaseErrors(() {
      return _client.rpc<int>(
        'process_overdue_tasks',
        params: <String, Object>{'p_today': formatPostgresDate(today)},
      );
    });
  }

  /// Opens a realtime channel that adds an event to [changes] whenever a
  /// row of the task tables changes, or project membership does. Joining or
  /// leaving a project changes which tasks row-level security shows without
  /// touching any task row, so without it lists would keep tasks the user
  /// can no longer open.
  RealtimeChannel _subscribeToChanges(StreamController<void> changes) {
    RealtimeChannel channel = _client.channel(
      'scheduled-tasks-${_channelCount++}',
    );
    for (final String table in <String>[
      'tasks',
      'task_assignees',
      'task_occurrences',
      'project_members',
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

  /// Throws when [rows] is empty, which is how row-level security answers a
  /// change the user isn't allowed to make.
  static void _requireChangedRow(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) {
      throw const RepositoryException(
        "You don't have permission to change this task.",
      );
    }
  }

  /// PostgREST filter for the tasks with [taskIds] plus every recurring task
  /// that starts on or before [day].
  static String _scheduledFilter(Set<String> taskIds, String day) {
    final String recurring = 'and(recurrence.not.is.null,start_date.lte.$day)';
    if (taskIds.isEmpty) {
      return recurring;
    }
    return 'id.in.(${taskIds.join(',')}),$recurring';
  }

  /// Parses a task row that embeds its `task_assignees` rows.
  static TaskDto _toDtoWithAssignees(Map<String, dynamic> row) {
    final List<String> assigneeIds = (row['task_assignees'] as List<dynamic>)
        .map((dynamic assignee) {
          return (assignee as Map<String, dynamic>)['user_id'] as String;
        })
        .toList();
    return _toDto(row, assigneeIds: assigneeIds);
  }

  /// Parses a task row; [assigneeIds] come from a separate table. `date`
  /// columns arrive as `YYYY-MM-DD` and parse to local midnight.
  static TaskDto _toDto(
    Map<String, dynamic> row, {
    required List<String> assigneeIds,
  }) {
    return TaskDto(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['description'] as String,
      priority: row['priority'] as String,
      estimatedMinutes: row['estimated_minutes'] as int,
      typeId: row['type_id'] as String?,
      projectId: row['project_id'] as String?,
      assigneeIds: assigneeIds,
      recurrence: row['recurrence'] as String?,
      startDate: DateTime.parse(row['start_date'] as String),
      createdBy: row['created_by'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      escalatedOn: _parseDate(row['escalated_on']),
      escalatedFromDate: _parseDate(row['escalated_from_date']),
      escalatedFromPriority: row['escalated_from_priority'] as String?,
    );
  }

  static DateTime? _parseDate(Object? value) {
    return value == null ? null : DateTime.parse(value as String);
  }
}
