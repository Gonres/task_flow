import '../../dto/project_membership_dto.dart';

/// Reads and changes who belongs to which project, so that the repository
/// doesn't depend on how or where rows are stored.
abstract interface class ProjectMembershipDao {
  /// Emits every membership the current user may see, and again whenever
  /// one changes.
  Stream<List<ProjectMembershipDto>> streamAll();

  /// Adds the user with [userId] to the project with [projectId], or takes
  /// them off it when [isMember] is false. Taking someone off also takes
  /// them off the project's tasks, and hands tasks nobody else is assigned
  /// to over to the current user, in one transaction.
  Future<void> update({
    required String projectId,
    required String userId,
    required bool isMember,
  });
}
