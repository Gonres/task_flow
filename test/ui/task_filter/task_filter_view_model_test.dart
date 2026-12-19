import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/project.dart';
import 'package:task_flow/domain/models/task_type.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/task_filter/view_model/task_filter_view_model.dart';

void main() {
  late TaskFilterViewModel viewModel;

  setUp(() async {
    viewModel = TaskFilterViewModel(
      memberRepository: FakeMemberRepository(),
      projectRepository: FakeProjectRepository(
        projects: const <Project>[
          Project(id: 'p-web', name: 'Web Client'),
          Project(id: 'p-old', name: 'Old site', isArchived: true),
        ],
      ),
      taskRepository: FakeTaskRepository(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha Khan'),
    );
    await pumpEventQueue();
  });

  tearDown(() => viewModel.dispose());

  test('labels the assignee as My tasks or by name', () async {
    expect(viewModel.assigneeLabel, isNull);

    viewModel.setAssignee('user-1');
    expect(viewModel.assigneeLabel, 'My tasks');

    viewModel.setAssignee('user-2');
    expect(viewModel.assigneeLabel, 'Elena Petrou');
  });

  test('counts filters but not the search text', () {
    viewModel
      ..setQuery('demo')
      ..setAssignee('user-1')
      ..togglePriority(Priority.high)
      ..togglePriority(Priority.low);
    expect(viewModel.filterCount, 3);

    viewModel.togglePriority(Priority.low);
    expect(viewModel.filter.priorities, <Priority>{Priority.high});
    expect(viewModel.filter.query, 'demo');
    expect(viewModel.filter.assigneeId, 'user-1');
  });

  test('filters by type, counts it and names it for the cards', () {
    expect(viewModel.typeOptions.map((TaskType type) => type.name), <String>[
      'Bug',
      'Feature',
      'Operations',
      'Research',
    ]);

    viewModel.setType('bug');

    expect(viewModel.filter.typeId, 'bug');
    expect(viewModel.filterCount, 1);
    expect(viewModel.typeName('bug'), 'Bug');
    expect(viewModel.typeName(null), isNull);

    viewModel.clear();
    expect(viewModel.filter.typeId, isNull);
  });

  test('closing the search drops its text but keeps the filters', () {
    viewModel
      ..openSearch()
      ..setQuery('demo')
      ..togglePriority(Priority.high)
      ..closeSearch();

    expect(viewModel.isSearching, isFalse);
    expect(viewModel.filter.query, isEmpty);
    expect(viewModel.filter.priorities, <Priority>{Priority.high});
  });

  test('clear drops everything', () {
    viewModel
      ..openSearch()
      ..setQuery('demo')
      ..setAssignee('user-2')
      ..clear();

    expect(viewModel.filter.isActive, isFalse);
    expect(viewModel.isSearching, isFalse);
  });

  test('filters by project and names projects for the cards', () {
    expect(viewModel.projectOptions.map((Project p) => p.name), <String>[
      'Web Client',
    ]);
    expect(viewModel.projectName('p-old'), 'Old site');
    expect(viewModel.projectName(null), isNull);

    viewModel.setProject('p-web');
    expect(viewModel.filter.projectId, 'p-web');
    expect(viewModel.filterCount, 1);

    viewModel.togglePriority(Priority.high);
    expect(viewModel.filter.projectId, 'p-web', reason: 'kept');
  });
}
