import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../domain/models/user.dart';
import '../../domain/models/user_role.dart';
import 'member_repository.dart';
import 'translate_supabase_errors.dart';

/// Reads team members from the `profiles` table, which a database trigger
/// fills when someone signs up.
class SupabaseMemberRepository implements MemberRepository {
  new({required this._client});

  final SupabaseClient _client;

  @override
  Stream<List<User>> streamMembers() {
    return translateSupabaseStreamErrors(
      _client
          .from('profiles')
          .stream(primaryKey: <String>['id'])
          .order('full_name', ascending: true)
          .map((List<Map<String, dynamic>> rows) => rows.map(_toUser).toList()),
    );
  }

  /// Updates the profile; row-level security lets only admins do it, and a
  /// database trigger refuses to demote the last admin.
  @override
  Future<void> updateRole({
    required String userId,
    required UserRole role,
  }) async {
    await translateSupabaseErrors(() {
      return _client
          .from('profiles')
          .update(<String, Object>{'role': role.name})
          .eq('id', userId);
    });
  }

  static User _toUser(Map<String, dynamic> row) {
    return User(
      id: row['id'] as String,
      email: row['email'] as String,
      name: row['full_name'] as String,
      role: UserRole.values.byName(row['role'] as String),
    );
  }
}
