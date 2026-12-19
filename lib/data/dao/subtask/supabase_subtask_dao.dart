import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/subtask_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import 'subtask_dao.dart';

/// Accesses the `subtasks` table.
class SupabaseSubtaskDao implements SubtaskDao {
  new({required this._client});

  static const String _table = 'subtasks';

  final SupabaseClient _client;

  @override
  Stream<List<SubtaskDto>> streamByTaskId(String taskId) {
    return translateSupabaseStreamErrors(
      _client
          .from(_table)
          .stream(primaryKey: <String>['id'])
          .eq('task_id', taskId)
          .order('created_at', ascending: true)
          .map(_toDtos),
    );
  }

  @override
  Future<void> insert({required String taskId, required String title}) async {
    await translateSupabaseErrors(() {
      return _client.from(_table).insert(<String, Object>{
        'task_id': taskId,
        'title': title,
      });
    });
  }

  @override
  Future<void> update(String id, {required bool isDone}) async {
    await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .update(<String, Object>{'is_done': isDone})
          .eq('id', id);
    });
  }

  static List<SubtaskDto> _toDtos(List<Map<String, dynamic>> rows) {
    return rows.map(_toDto).toList();
  }

  static SubtaskDto _toDto(Map<String, dynamic> row) {
    return SubtaskDto(
      id: row['id'] as String,
      taskId: row['task_id'] as String,
      title: row['title'] as String,
      isDone: row['is_done'] as bool,
    );
  }
}
