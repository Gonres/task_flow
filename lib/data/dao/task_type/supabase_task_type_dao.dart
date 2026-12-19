import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/task_type_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import 'task_type_dao.dart';

/// Accesses the `task_types` table.
class SupabaseTaskTypeDao implements TaskTypeDao {
  new({required this._client});

  final SupabaseClient _client;

  @override
  Stream<List<TaskTypeDto>> streamAll() {
    return translateSupabaseStreamErrors(
      _client
          .from('task_types')
          .stream(primaryKey: <String>['id'])
          .order('name', ascending: true)
          .map(_toDtos),
    );
  }

  static List<TaskTypeDto> _toDtos(List<Map<String, dynamic>> rows) {
    return rows.map(_toDto).toList();
  }

  static TaskTypeDto _toDto(Map<String, dynamic> row) {
    return TaskTypeDto(
      id: row['id'] as String,
      name: row['name'] as String,
      colorHex: row['color_hex'] as String,
    );
  }
}
