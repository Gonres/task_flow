import '../../../domain/models/user.dart';
import '../../../domain/models/user_role.dart';
import '../../dao/member/member_dao.dart';
import '../../dto/member_dto.dart';

/// The team's members, for example to assign them to tasks, show who wrote
/// a comment, or let admins change roles (UC-10). Stored through a
/// [MemberDao] and turned into domain users, so that it works with any
/// storage the DAO hides.
class MemberRepository({required this._dao}) {
  final MemberDao _dao;

  /// Emits all team members sorted by name, removed ones included, and again
  /// whenever someone joins, is removed, or a name or role changes.
  Stream<List<User>> streamMembers() {
    return _dao.streamAll().map(_toUsers);
  }

  /// Gives the member with [userId] the [role]. Only admins may do this.
  /// Throws a `RepositoryException` when that would leave the team without
  /// an admin.
  Future<void> updateRole({required String userId, required UserRole role}) {
    return _dao.updateRole(userId, role.name);
  }

  /// Removes the member with [userId] from the team, or restores them when
  /// [isActive] is true. Only admins may do this, and not to themselves. A
  /// removed member is taken off every task; tasks nobody else is assigned
  /// to go to the admin who removed them.
  Future<void> updateMemberActive({
    required String userId,
    required bool isActive,
  }) {
    return _dao.updateActive(userId, isActive: isActive);
  }

  static List<User> _toUsers(List<MemberDto> rows) {
    return rows.map(_toUser).toList();
  }

  static User _toUser(MemberDto row) {
    return User(
      id: row.id,
      email: row.email,
      name: row.fullName,
      role: UserRole.values.byName(row.role),
      isActive: row.isActive,
    );
  }
}
