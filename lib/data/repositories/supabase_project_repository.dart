import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/project.dart';
import 'project_repository.dart';
import 'translate_supabase_errors.dart';

/// Stores projects in the `projects` table. Row-level security lets everyone
/// read them and only admins change them.
class SupabaseProjectRepository implements ProjectRepository {
  new({required this._client});

  final SupabaseClient _client;

  @override
  Stream<List<Project>> streamProjects() {
    return translateSupabaseStreamErrors(
      _client
          .from('projects')
          .stream(primaryKey: <String>['id'])
          .order('name', ascending: true)
          .map((List<Map<String, dynamic>> rows) {
            return rows.map(_toProject).toList();
          }),
    );
  }

  @override
  Future<void> createProject({
    required String name,
    String description = '',
  }) async {
    await translateSupabaseErrors(() {
      return _client.from('projects').insert(<String, Object>{
        'name': name,
        'description': description,
      });
    });
  }

  @override
  Future<void> renameProject({
    required String projectId,
    required String name,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from('projects')
          .update(<String, Object>{'name': name})
          .eq('id', projectId);
    });
  }

  @override
  Future<void> updateProjectArchived({
    required String projectId,
    required bool isArchived,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from('projects')
          .update(<String, Object>{'is_archived': isArchived})
          .eq('id', projectId);
    });
  }

  static Project _toProject(Map<String, dynamic> row) {
    return Project(
      id: row['id'] as String,
      name: row['name'] as String,
      description: row['description'] as String,
      isArchived: row['is_archived'] as bool,
    );
  }
}
