import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/dao/project/project_dao.dart';
import 'package:task_flow/data/dto/project_dto.dart';
import 'package:task_flow/data/repositories/project/project_repository.dart';
import 'package:task_flow/domain/models/project.dart';

void main() {
  test('turns rows into projects and changes them through the DAO', () async {
    final _MemoryProjectDao dao = _MemoryProjectDao();
    final ProjectRepository repository = ProjectRepository(dao: dao);

    await repository.createProject(name: 'Website');
    await repository.renameProject(projectId: '1', name: 'Web');
    await repository.updateProjectArchived(projectId: '1', isArchived: true);

    final List<Project> projects = await repository.streamProjects().first;
    expect(projects.single.id, '1');
    expect(projects.single.name, 'Web');
    expect(projects.single.isArchived, isTrue);
  });
}

/// Keeps rows in a list, so that the repository is tested without Supabase.
class _MemoryProjectDao implements ProjectDao {
  final List<ProjectDto> _rows = <ProjectDto>[];

  @override
  Stream<List<ProjectDto>> streamAll() {
    return Stream<List<ProjectDto>>.value(List<ProjectDto>.of(_rows));
  }

  @override
  Future<void> insert({
    required String name,
    required String description,
  }) async {
    _rows.add(
      ProjectDto(
        id: '${_rows.length + 1}',
        name: name,
        description: description,
        isArchived: false,
      ),
    );
  }

  @override
  Future<void> update(String id, {String? name, bool? isArchived}) async {
    final int index = _rows.indexWhere((ProjectDto row) => row.id == id);
    final ProjectDto row = _rows[index];
    _rows[index] = ProjectDto(
      id: row.id,
      name: name ?? row.name,
      description: row.description,
      isArchived: isArchived ?? row.isArchived,
    );
  }
}
