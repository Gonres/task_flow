import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/project_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import 'project_dao.dart';

/// Accesses the `projects` table through Supabase. Row-level security lets
/// everyone read it and only admins change it.
class SupabaseProjectDao implements ProjectDao {
  new({required this._client});

  static const String _table = 'projects';

  final SupabaseClient _client;

  @override
  Stream<List<ProjectDto>> streamAll() {
    return translateSupabaseStreamErrors(
      _client
          .from(_table)
          .stream(primaryKey: <String>['id'])
          .order('name', ascending: true)
          .map(_toDtos),
    );
  }

  @override
  Future<void> insert({
    required String name,
    required String description,
  }) async {
    await translateSupabaseErrors(() {
      return _client.from(_table).insert(<String, Object>{
        'name': name,
        'description': description,
      });
    });
  }

  @override
  Future<void> update(String id, {String? name, bool? isArchived}) async {
    final Map<String, Object> changes = <String, Object>{
      'name': ?name,
      'is_archived': ?isArchived,
    };
    await translateSupabaseErrors(() {
      return _client.from(_table).update(changes).eq('id', id);
    });
  }

  static List<ProjectDto> _toDtos(List<Map<String, dynamic>> rows) {
    return rows.map(_toDto).toList();
  }

  /// Parses a `projects` row. Throws a `TypeError` when a column is missing
  /// or has an unexpected type.
  static ProjectDto _toDto(Map<String, dynamic> row) {
    return ProjectDto(
      id: row['id'] as String,
      name: row['name'] as String,
      description: row['description'] as String,
      isArchived: row['is_archived'] as bool,
    );
  }
}
