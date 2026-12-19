import '../../../domain/models/project.dart';
import '../../dao/project/project_dao.dart';
import '../../dto/project_dto.dart';

/// The team's projects (UC-10), stored through a [ProjectDao]. Everyone can
/// read them; only admins may change them. Turns rows into domain projects,
/// so that it works with any storage the DAO hides.
class ProjectRepository({required this._dao}) {
  final ProjectDao _dao;

  /// Emits all projects, archived ones included, sorted by name, and again
  /// whenever one changes.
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
