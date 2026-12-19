import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dto/member_dto.dart';
import '../../repositories/translate_supabase_errors.dart';
import 'member_dao.dart';

/// Accesses the `profiles` table, which a database trigger fills when
/// someone signs up. Row-level security lets only admins change roles, and
/// a trigger refuses to demote the last admin.
class SupabaseMemberDao implements MemberDao {
  new({required this._client});

  static const String _table = 'profiles';

  final SupabaseClient _client;

  @override
  Stream<List<MemberDto>> streamAll() {
    return translateSupabaseStreamErrors(
      _client
          .from(_table)
          .stream(primaryKey: <String>['id'])
          .order('full_name', ascending: true)
          .map(_toDtos),
    );
  }

  @override
  Future<void> updateRole(String id, String role) async {
    await translateSupabaseErrors(() {
      return _client
          .from(_table)
          .update(<String, Object>{'role': role})
          .eq('id', id);
    });
  }

  /// Calls the `set_member_active` database function, which also hands a
  /// removed member's tasks over in the same transaction.
  @override
  Future<void> updateActive(String id, {required bool isActive}) async {
    await translateSupabaseErrors(() {
      return _client.rpc<void>(
        'set_member_active',
        params: <String, Object>{'p_user_id': id, 'p_is_active': isActive},
      );
    });
  }

  static List<MemberDto> _toDtos(List<Map<String, dynamic>> rows) {
    return rows.map(_toDto).toList();
  }

  /// Parses a profile row. Treats a missing `is_active` as active, so that
  /// the app still works before the `remove_members` migration is applied.
  static MemberDto _toDto(Map<String, dynamic> row) {
    return MemberDto(
      id: row['id'] as String,
      email: row['email'] as String,
      fullName: row['full_name'] as String,
      role: row['role'] as String,
      isActive: row['is_active'] as bool? ?? true,
    );
  }
}
