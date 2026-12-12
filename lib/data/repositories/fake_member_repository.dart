import '../../domain/models/user.dart';
import 'member_repository.dart';

/// In-memory team for tests and for running the app without Supabase. The
/// first member has the id the fake sign-in returns, so that the signed-in
/// user is part of the team.
class FakeMemberRepository implements MemberRepository {
  new({
    this.members = const <User>[
      User(id: 'user-1', email: 'aisha@taskflow.app', name: 'Aisha Khan'),
      User(id: 'user-2', email: 'elena@taskflow.app', name: 'Elena Petrou'),
      User(id: 'user-3', email: 'marco@taskflow.app', name: 'Marco Rossi'),
    ],
  });

  final List<User> members;

  @override
  Stream<List<User>> streamMembers() => Stream<List<User>>.value(members);
}
