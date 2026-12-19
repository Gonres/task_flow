import 'dart:async';

import '../../../domain/models/project.dart';
import '../repository_exception.dart';
import 'project_repository.dart';

/// In-memory projects for tests and for running the app without Supabase.
class FakeProjectRepository implements ProjectRepository {
  new({List<Project> projects = const <Project>[]})
    : _projects = <Project>[...projects];

  final List<Project> _projects;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  /// Emits the projects right away and after every change. Subscribes to
  /// changes first, so that none slips in before the first emission.
  @override
  Stream<List<Project>> streamProjects() {
    StreamSubscription<void>? subscription;
    late final StreamController<List<Project>> controller;
    controller = StreamController<List<Project>>(
      onListen: () {
        subscription = _changes.stream.listen((_) => controller.add(_sorted()));
        controller.add(_sorted());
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
