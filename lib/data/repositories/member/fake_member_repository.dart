import 'dart:async';

import '../../../domain/models/user.dart';
import '../../../domain/models/user_role.dart';
import '../repository_exception.dart';
import 'member_repository.dart';

/// In-memory team for tests and for running the app without Supabase. The
/// first member is an admin with the id the fake sign-in returns, so that
/// the signed-in user can try the admin features. [currentUserId] is who
/// the fake acts as, for the rule that nobody removes themselves.
class FakeMemberRepository implements MemberRepository {
  new({
    this.currentUserId = 'user-1',
    List<User> members = const <User>[
      User(
        id: 'user-1',
        email: 'aisha@taskflow.app',
        name: 'Aisha Khan',
        role: UserRole.admin,
      ),
      User(id: 'user-2', email: 'elena@taskflow.app', name: 'Elena Petrou'),
      User(id: 'user-3', email: 'marco@taskflow.app', name: 'Marco Rossi'),
    ],
  }) : _members = <User>[...members];

  final String currentUserId;
  final List<User> _members;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Emits the members right away and after every change. Subscribes to
  /// changes first, so that none slips in before the first emission.
  @override
  Stream<List<User>> streamMembers() {
    StreamSubscription<void>? subscription;
    late final StreamController<List<User>> controller;
    controller = StreamController<List<User>>(
      onListen: () {
        subscription = _changes.stream.listen((_) => controller.add(_sorted()));
        controller.add(_sorted());
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  /// Changes the role like the database does, including its refusal to
  /// demote the last admin.
  @override
  Future<void> updateRole({
    required String userId,
    required UserRole role,
  }) async {
    final int index = _members.indexWhere((User m) => m.id == userId);
    if (index < 0) {
      return;
    }
    final bool otherAdmin = _members.any((User m) {
      return m.isAdmin && m.id != userId;
    });
    if (role != UserRole.admin && !otherAdmin) {
      throw const RepositoryException('The team needs at least one admin.');
    }
    final User old = _members[index];
    _members[index] = User(
      id: old.id,
      email: old.email,
      name: old.name,
      role: role,
      isActive: old.isActive,
    );
    _changes.add(null);
  }

  /// Removes or restores like the database does, but without handing tasks
  /// over, because the fake team doesn't know the tasks.
  @override
  Future<void> updateMemberActive({
    required String userId,
    required bool isActive,
  }) async {
    if (userId == currentUserId) {
      throw const RepositoryException(
        'You can’t remove yourself from the team.',
      );
    }
    final int index = _members.indexWhere((User m) => m.id == userId);
    if (index < 0) {
      return;
    }
    final User old = _members[index];
    _members[index] = User(
      id: old.id,
      email: old.email,
      name: old.name,
      role: isActive ? old.role : UserRole.member,
      isActive: isActive,
    );
    _changes.add(null);
  }

  List<User> _sorted() {
    return <User>[..._members]
      ..sort((User a, User b) => a.name.compareTo(b.name));
  }
}
