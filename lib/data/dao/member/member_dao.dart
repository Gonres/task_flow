import '../../dto/member_dto.dart';

/// Reads and writes the team's profiles, with no business rules, so that
/// the repository doesn't depend on how or where rows are stored.
abstract interface class MemberDao {
  /// Emits all profiles sorted by name, removed members included, and again
  /// whenever one changes.
  Stream<List<MemberDto>> streamAll();

  /// Sets the role of the member with [id] to [role], a `UserRole` name.
  /// Throws a `RepositoryException` when that would leave the team without
  /// an admin.
  Future<void> updateRole(String id, String role);

  /// Removes the member with [id], or restores them when [isActive] is true.
  /// Removing also takes them off every task and hands tasks nobody else is
  /// assigned to over to the current user, in one transaction.
  Future<void> updateActive(String id, {required bool isActive});
}
