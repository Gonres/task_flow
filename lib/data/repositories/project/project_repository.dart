import '../../../domain/models/project.dart';
import '../../../domain/models/project_membership.dart';
import '../../dao/project/project_dao.dart';
import '../../dao/project_membership/project_membership_dao.dart';
import '../../dto/project_dto.dart';
import '../../dto/project_membership_dto.dart';

/// The team's projects (UC-10) and who belongs to them, stored through
/// DAOs. Admins see and manage every project; members see only the ones
/// they belong to. Turns rows into domain models, so that it works with any
/// storage the DAOs hide.
class ProjectRepository({required this._dao, required this._memberships}) {
  final ProjectDao _dao;
  final ProjectMembershipDao _memberships;

  /// Emits the projects the current user may see, archived ones included,
  /// sorted by name, and again whenever one changes.
  Stream<List<Project>> streamProjects() {
    return _dao.streamAll().map(_toProjects);
  }

  /// Adds a project named [name]. Throws a `RepositoryException` when the
  /// name is taken.
  Future<void> createProject({required String name, String description = ''}) {
    return _dao.insert(name: name, description: description);
  }

  /// Renames the project with [projectId] to [name].
  Future<void> renameProject({
    required String projectId,
    required String name,
  }) {
    return _dao.update(projectId, name: name);
  }

  /// Archives the project with [projectId], or restores it when
  /// [isArchived] is false.
  Future<void> updateProjectArchived({
    required String projectId,
    required bool isArchived,
  }) {
    return _dao.update(projectId, isArchived: isArchived);
  }

  /// Emits who belongs to which project, for the projects the current user
  /// may see, and again whenever someone joins or leaves one.
  Stream<List<ProjectMembership>> streamMemberships() {
    return _memberships.streamAll().map(_toMemberships);
  }

  /// Adds the user with [userId] to the project with [projectId], or takes
  /// them off it when [isMember] is false. Only admins may do this. Someone
  /// taken off a project is taken off its tasks too; tasks nobody else is
  /// assigned to go to the admin who took them off.
  Future<void> updateMembership({
    required String projectId,
    required String userId,
    required bool isMember,
  }) {
    return _memberships.update(
      projectId: projectId,
      userId: userId,
      isMember: isMember,
    );
  }

  static List<ProjectMembership> _toMemberships(
    List<ProjectMembershipDto> rows,
  ) {
    return rows.map(_toMembership).toList();
  }

  static ProjectMembership _toMembership(ProjectMembershipDto row) {
    return ProjectMembership(projectId: row.projectId, userId: row.userId);
  }

  static List<Project> _toProjects(List<ProjectDto> rows) {
    return rows.map(_toProject).toList();
  }

  static Project _toProject(ProjectDto row) {
    return Project(
      id: row.id,
      name: row.name,
      description: row.description,
      isArchived: row.isArchived,
    );
  }
}
