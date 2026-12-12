import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../domain/models/user.dart';
import 'member_repository.dart';

/// Reads team members from the `profiles` table, which a database trigger
/// fills when someone signs up.
class SupabaseMemberRepository implements MemberRepository {
  new({required this._client});

  final SupabaseClient _client;

  @override
  Stream<List<User>> streamMembers() {
    return _client
        .from('profiles')
        .stream(primaryKey: <String>['id'])
        .order('full_name', ascending: true)
        .map((List<Map<String, dynamic>> rows) => rows.map(_toUser).toList());
  }

  static User _toUser(Map<String, dynamic> row) {
    return User(
      id: row['id'] as String,
      email: row['email'] as String,
      name: row['full_name'] as String,
    );
  }
}
