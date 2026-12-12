import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/fake_member_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/task_filter/view_model/task_filter_view_model.dart';

void main() {
  late TaskFilterViewModel viewModel;

  setUp(() async {
    viewModel = TaskFilterViewModel(
      memberRepository: FakeMemberRepository(),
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
}
