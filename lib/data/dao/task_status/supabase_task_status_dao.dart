import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/task_status_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import 'task_status_dao.dart';

/// Accesses the `task_statuses` table. Row-level security lets only admins
/// change it.
class SupabaseTaskStatusDao implements TaskStatusDao {
  new({required this._client});

  static const String _table = 'task_statuses';

  final SupabaseClient _client;

  @override
  Stream<List<TaskStatusDto>> streamAll() {
    return translateSupabaseStreamErrors(
      _client
          .from(_table)
          .stream(primaryKey: <String>['id'])
          .order('sort_order', ascending: true)
          .map(_toDtos),
    );
  }

  @override
  Future<TaskStatusDto> insert({
    required String name,
    required int sortOrder,
  }) async {
    final Map<String, dynamic> row = await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .insert(<String, Object>{'name': name, 'sort_order': sortOrder})
          .select()
          .single();
    });
    return _toDto(row);
  }

  @override
  Future<void> update(String id, {required String name}) async {
    await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .update(<String, Object>{'name': name})
          .eq('id', id);
    });
  }

  /// Calls the `delete_status` database function, which moves the status's
  /// tasks to the first status before deleting it.
  @override
  Future<void> delete(String id) async {
    await translateSupabaseErrors(() {
      return _client.rpc<void>(
        'delete_status',
        params: <String, Object>{'p_status_id': id},
      );
    });
  }

  static List<TaskStatusDto> _toDtos(List<Map<String, dynamic>> rows) {
    return rows.map(_toDto).toList();
  }

  static TaskStatusDto _toDto(Map<String, dynamic> row) {
    return TaskStatusDto(
      id: row['id'] as String,
      name: row['name'] as String,
      sortOrder: row['sort_order'] as int,
      isDone: row['is_done'] as bool,
      isDefault: row['is_default'] as bool,
    );
  }
}
