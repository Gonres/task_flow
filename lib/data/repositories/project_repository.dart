import '../../domain/models/project.dart';

/// Contract for the team's projects (UC-10). Everyone can read them; only
/// admins may change them.
abstract class ProjectRepository {
  /// Emits all projects, archived ones included, sorted by name, and again
  /// whenever one changes.
  Stream<List<Project>> streamProjects();

  /// Adds a project named [name]. Throws a `RepositoryException` when the
  /// name is taken.
  Future<void> createProject({required String name, String description = ''});

  /// Renames the project with [projectId] to [name].
  Future<void> renameProject({required String projectId, required String name});

  /// Archives the project with [projectId], or restores it when
  /// [isArchived] is false.
  Future<void> updateProjectArchived({
    required String projectId,
    required bool isArchived,
  });
}
