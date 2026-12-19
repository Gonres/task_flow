import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/task_occurrence_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import '../_format_postgres_date.dart';
import 'task_occurrence_dao.dart';

/// Accesses the `task_occurrences` table, keyed by task and date.
class SupabaseTaskOccurrenceDao implements TaskOccurrenceDao {
  new({required this._client});

  static const String _table = 'task_occurrences';
  static const String _columns = 'task_id, date, status_id';

  final SupabaseClient _client;

  @override
  Future<List<TaskOccurrenceDto>> listAll() async {
    final List<Map<String, dynamic>> rows = await translateSupabaseErrors(() {
      return _client.from(_table).select(_columns);
    });
    return rows.map(_toDto).toList();
  }

  @override
  Future<List<TaskOccurrenceDto>> searchBetween({
    required DateTime first,
    required DateTime last,
  }) async {
    final List<Map<String, dynamic>> rows = await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .select(_columns)
          .gte('date', formatPostgresDate(first))
          .lte('date', formatPostgresDate(last));
    });
    return rows.map(_toDto).toList();
  }

  @override
  Future<void> upsertStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  }) async {
    await translateSupabaseErrors(() {
      return _client.from(_table).upsert(<String, Object>{
        'task_id': taskId,
        'date': formatPostgresDate(date),
        'status_id': statusId,
      }, onConflict: 'task_id,date');
    });
  }

  @override
  Future<void> updateDate({
    required String taskId,
    required DateTime from,
    required DateTime to,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .update(<String, Object>{'date': formatPostgresDate(to)})
          .eq('task_id', taskId)
          .eq('date', formatPostgresDate(from));
    });
  }

  /// Parses an occurrence row. `date` columns arrive as `YYYY-MM-DD`, which
  /// parses to local midnight like the app's other dates.
  static TaskOccurrenceDto _toDto(Map<String, dynamic> row) {
    return TaskOccurrenceDto(
      taskId: row['task_id'] as String,
      date: DateTime.parse(row['date'] as String),
      statusId: row['status_id'] as String,
    );
  }
}
