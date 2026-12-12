import '../../domain/models/user.dart';
import '../../domain/models/user_role.dart';

/// Contract for the team's members, for example to assign them to tasks,
/// show who wrote a comment, or let admins change roles (UC-10).
abstract class MemberRepository {
  /// Emits all team members sorted by name, and again whenever someone joins
  /// or a name or role changes.
  Stream<List<User>> streamMembers();

  /// Gives the member with [userId] the [role]. Only admins may do this.
  /// Throws a `RepositoryException` when that would leave the team without
  /// an admin.
  Future<void> updateRole({required String userId, required UserRole role});
}
