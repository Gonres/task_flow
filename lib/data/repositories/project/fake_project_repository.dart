import 'dart:async';

import '../../../domain/models/project.dart';
import '../../../domain/models/project_membership.dart';
import '../repository_exception.dart';
import 'project_repository.dart';

/// In-memory projects and memberships for tests and for running the app
/// without Supabase. Shows every project, as Supabase does for admins.
class FakeProjectRepository implements ProjectRepository {
  new({
    List<Project> projects = const <Project>[],
    List<ProjectMembership> memberships = const <ProjectMembership>[],
  }) : _projects = <Project>[...projects],
       _memberships = <ProjectMembership>[...memberships];

  final List<Project> _projects;
  final List<ProjectMembership> _memberships;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  @override
  Stream<List<Project>> streamProjects() => _streamOf(_sorted);

  @override
  Stream<List<ProjectMembership>> streamMemberships() {
    return _streamOf(() => List<ProjectMembership>.of(_memberships));
  }

  @override
  Future<void> updateMembership({
    required String projectId,
    required String userId,
    required bool isMember,
  }) async {
    _memberships.removeWhere((ProjectMembership m) {
      return m.projectId == projectId && m.userId == userId;
    });
    if (isMember) {
      _memberships.add(ProjectMembership(projectId: projectId, userId: userId));
    }
    _changes.add(null);
  }

  /// Emits [snapshot] right away and after every change. Subscribes to
  /// changes first, so that none slips in before the first emission.
  Stream<T> _streamOf<T>(T Function() snapshot) {
    StreamSubscription<void>? subscription;
    late final StreamController<T> controller;
    controller = StreamController<T>(
      onListen: () {
        subscription = _changes.stream.listen(
          (_) => controller.add(snapshot()),
        );
        controller.add(snapshot());
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<void> createProject({
    required String name,
    String description = '',
  }) async {
    _ensureFree(name, exceptId: null);
    _projects.add(
      Project(id: 'project-${_nextId++}', name: name, description: description),
    );
    _changes.add(null);
  }

  @override
  Future<void> renameProject({
    required String projectId,
    required String name,
  }) async {
    _ensureFree(name, exceptId: projectId);
    _replace(projectId, (Project old) {
      return Project(
        id: old.id,
        name: name,
        description: old.description,
        isArchived: old.isArchived,
      );
    });
  }

  @override
  Future<void> updateProjectArchived({
    required String projectId,
    required bool isArchived,
  }) async {
    _replace(projectId, (Project old) {
      return Project(
        id: old.id,
        name: old.name,
        description: old.description,
        isArchived: isArchived,
      );
    });
  }

  /// Refuses [name] when another project already uses it, ignoring case,
  /// like the database's unique index.
  void _ensureFree(String name, {required String? exceptId}) {
    final bool taken = _projects.any((Project p) {
      return p.id != exceptId && p.name.toLowerCase() == name.toLowerCase();
    });
    if (taken) {
      throw const RepositoryException('That name is already taken.');
    }
  }

  void _replace(String projectId, Project Function(Project old) change) {
    final int index = _projects.indexWhere((Project p) => p.id == projectId);
    if (index >= 0) {
      _projects[index] = change(_projects[index]);
      _changes.add(null);
    }
  }

  List<Project> _sorted() {
    return <Project>[..._projects]
      ..sort((Project a, Project b) => a.name.compareTo(b.name));
  }
}
