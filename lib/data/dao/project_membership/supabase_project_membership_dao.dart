import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/project_membership_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import 'project_membership_dao.dart';

/// Accesses the `project_members` table. Row-level security shows admins
/// every membership and members those of their own projects; changes go
/// through the `set_project_member` database function, which only admins
/// may call.
class SupabaseProjectMembershipDao implements ProjectMembershipDao {
  new({required this._client});

  final SupabaseClient _client;

  @override
  Stream<List<ProjectMembershipDto>> streamAll() {
    return translateSupabaseStreamErrors(
      _client
          .from('project_members')
          .stream(primaryKey: <String>['project_id', 'user_id'])
          .map(_toDtos),
    );
  }

  @override
  Future<void> update({
    required String projectId,
    required String userId,
    required bool isMember,
  }) async {
    await translateSupabaseErrors(() {
      return _client.rpc<void>(
        'set_project_member',
        params: <String, Object>{
          'p_project_id': projectId,
          'p_user_id': userId,
          'p_is_member': isMember,
        },
      );
    });
  }

  static List<ProjectMembershipDto> _toDtos(List<Map<String, dynamic>> rows) {
    return rows.map(_toDto).toList();
  }

  static ProjectMembershipDto _toDto(Map<String, dynamic> row) {
    return ProjectMembershipDto(
      projectId: row['project_id'] as String,
      userId: row['user_id'] as String,
    );
  }
}
