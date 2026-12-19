import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/repository_exception.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/task_status.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/home/view_model/home_tab.dart';
import 'package:task_flow/ui/home/view_model/home_view_model.dart';
import 'package:task_flow/ui/task_filter/view_model/task_filter_view_model.dart';

/// Thursday 12 March 2026.
final DateTime _today = DateTime(2026, 3, 12);

/// Repository that saves tasks but rejects every status change.
class _ReadOnlyStatusRepository extends FakeTaskRepository {
  @override
  Future<void> updateOccurrenceStatus({
    required String taskId,
    required DateTime date,
    required String statusId,
  }) async {
    throw const RepositoryException('No permission');
  }
}

TaskDraft _draft(
  String title, {
  Priority priority = Priority.medium,
  RecurrenceFrequency? recurrence,
  DateTime? startDate,
}) {
  return TaskDraft(
    title: title,
    priority: priority,
    estimatedMinutes: 30,
    recurrence: recurrence,
    startDate: startDate ?? _today,
  );
}

List<String> _titles(List<ScheduledTask> tasks) {
  return tasks.map((ScheduledTask scheduled) => scheduled.task.title).toList();
}

/// Repository whose live lists fail, like Supabase before the migrations
/// have been run.
class _UnmigratedRepository extends FakeTaskRepository {
  static const RepositoryException _error = RepositoryException(
    'The database isn’t set up yet.',
  );

  @override
  Stream<List<TaskStatus>> streamStatuses() =>
      Stream<List<TaskStatus>>.error(_error);

  @override
  Stream<List<ScheduledTask>> streamScheduledTasks(DateTime date) {
    return Stream<List<ScheduledTask>>.error(_error);
  }

  @override
  Future<int> processOverdueTasks(DateTime today) => Future<int>.error(_error);
}

/// A filter without criteria for the signed-in user.
TaskFilterViewModel _filter() {
  return TaskFilterViewModel(
    memberRepository: FakeMemberRepository(),
    projectRepository: FakeProjectRepository(),
    taskRepository: FakeTaskRepository(),
    user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
  );
}

void main() {
  late FakeTaskRepository repository;
  late HomeViewModel viewModel;

  setUp(() {
    repository = FakeTaskRepository();
    viewModel = HomeViewModel(
      taskRepository: repository,
      filterViewModel: _filter(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: DateTime(2026, 3, 12, 9, 41),
    );
  });

  tearDown(() => viewModel.dispose());

  test('starts on today with to-do filter and today tab', () async {
    expect(viewModel.selectedDate, _today);
    expect(viewModel.isTodaySelected, isTrue);
    expect(viewModel.dayLabel, 'Today · Thursday, 12');
    expect(viewModel.monthLabel, 'March');
    expect(viewModel.selectedStatusId, 'to-do');
    expect(viewModel.selectedTab, HomeTab.today);

    await pumpEventQueue();
    expect(viewModel.isLoading, isFalse);
    expect(viewModel.visibleTasks, isEmpty);
  });

  test('shows the three default statuses in workflow order', () {
    expect(viewModel.statuses.map((TaskStatus status) => status.name), <String>[
      'To Do',
      'In Progress',
      'Completed',
    ]);
  });

  test('the strip runs from today over the next six days', () {
    expect(viewModel.week.first, _today);
    expect(viewModel.week.last, DateTime(2026, 3, 18));
    expect(viewModel.week, hasLength(7));
  });

  test('month follows the selected day', () {
    viewModel.selectDate(DateTime(2026, 4, 2));
    expect(viewModel.monthLabel, 'April');
  });

  test('month shows the year only outside the current year', () {
    viewModel.selectDate(DateTime(2027, 1, 4));
    expect(viewModel.monthLabel, 'January 2027');
  });

  test('selecting another day shows its tasks', () async {
    await repository.createTask(_draft('Today task'));
    await repository.createTask(
      _draft('Friday task', startDate: DateTime(2026, 3, 13)),
    );

    viewModel.selectDate(DateTime(2026, 3, 13, 18));
    await pumpEventQueue();

    expect(viewModel.selectedDate, DateTime(2026, 3, 13));
    expect(viewModel.isTodaySelected, isFalse);
    expect(viewModel.dayLabel, 'Friday, 13');
    expect(_titles(viewModel.visibleTasks), <String>['Friday task']);
  });

  test('shows new tasks live, highest priority first', () async {
    await pumpEventQueue();
    await repository.createTask(_draft('Low', priority: Priority.low));
    await repository.createTask(_draft('High', priority: Priority.high));
    await pumpEventQueue();

    expect(_titles(viewModel.visibleTasks), <String>['High', 'Low']);
    expect(viewModel.taskCount(viewModel.statuses.first), 2);
  });

  test('changing status moves the card to the other column', () async {
    await repository.createTask(_draft('Demo'));
    await pumpEventQueue();
    final TaskStatus inProgress = viewModel.statuses[1];

    final Future<String?> change = viewModel.changeStatus(
      viewModel.visibleTasks.single,
      inProgress,
    );
    expect(viewModel.taskCount(inProgress), 1, reason: 'moves right away');
    expect(await change, isNull);
    await pumpEventQueue();

    expect(viewModel.visibleTasks, isEmpty);
    viewModel.selectStatus(inProgress);
    expect(_titles(viewModel.visibleTasks), <String>['Demo']);
  });

  test('a recurring task changes status on one day only', () async {
    await repository.createTask(
      _draft('Standup', recurrence: RecurrenceFrequency.daily),
    );
    await pumpEventQueue();
    await viewModel.changeStatus(
      viewModel.visibleTasks.single,
      viewModel.statuses.last,
    );

    viewModel.selectDate(DateTime(2026, 3, 13));
    await pumpEventQueue();

    expect(_titles(viewModel.visibleTasks), <String>['Standup']);
    expect(viewModel.selectedStatusId, 'to-do');
  });

  test('a rejected status change moves the card back', () async {
    final _ReadOnlyStatusRepository rejecting = _ReadOnlyStatusRepository();
    await rejecting.createTask(_draft('Demo'));
    final HomeViewModel rejectingViewModel = HomeViewModel(
      taskRepository: rejecting,
      filterViewModel: _filter(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: _today,
    );
    await pumpEventQueue();

    final String? error = await rejectingViewModel.changeStatus(
      rejectingViewModel.visibleTasks.single,
      rejectingViewModel.statuses.last,
    );

    expect(error, 'No permission');
    expect(_titles(rejectingViewModel.visibleTasks), <String>['Demo']);
    rejectingViewModel.dispose();
  });

  test('moves overdue tasks to today when it opens', () async {
    final FakeTaskRepository overdue = FakeTaskRepository();
    await overdue.createTask(
      _draft(
        'Yesterday',
        priority: Priority.low,
        startDate: DateTime(2026, 3, 11),
      ),
    );
    final HomeViewModel opened = HomeViewModel(
      taskRepository: overdue,
      filterViewModel: _filter(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: _today,
    );
    await pumpEventQueue();

    expect(_titles(opened.visibleTasks), <String>['Yesterday']);
    expect(opened.visibleTasks.single.task.priority, Priority.medium);
    expect(opened.movedTaskCount, 1);
    opened.dispose();
  });

  test('shows and counts only tasks matching the filter', () async {
    await repository.createTask(_draft('Fix login', priority: Priority.high));
    await repository.createTask(_draft('Write docs', priority: Priority.low));
    await pumpEventQueue();

    viewModel.filterViewModel.setQuery('login');
    expect(_titles(viewModel.visibleTasks), <String>['Fix login']);

    viewModel.filterViewModel
      ..setQuery('')
      ..togglePriority(Priority.low);
    expect(_titles(viewModel.visibleTasks), <String>['Write docs']);
    expect(viewModel.taskCount(viewModel.statuses.first), 1);
  });

  test('adding a status puts it before Completed and selects it', () async {
    await pumpEventQueue();

    expect(await viewModel.addStatus('  In Review '), isNull);
    await pumpEventQueue();

    expect(viewModel.statuses.map((TaskStatus status) => status.name), <String>[
      'To Do',
      'In Progress',
      'In Review',
      'Completed',
    ]);
    expect(viewModel.statuses[2].id, viewModel.selectedStatusId);
  });

  test('refuses empty and duplicate status names', () async {
    expect(await viewModel.addStatus('  '), 'Enter a name for the status');
    expect(
      await viewModel.addStatus('completed'),
      'A status named "completed" already exists',
    );
    expect(viewModel.statuses, hasLength(3));
  });

  test('shows a setup error instead of crashing', () async {
    final HomeViewModel broken = HomeViewModel(
      taskRepository: _UnmigratedRepository(),
      filterViewModel: _filter(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: _today,
    );
    await pumpEventQueue();

    expect(broken.isLoading, isFalse);
    expect(broken.loadError, 'The database isn’t set up yet.');
    broken.dispose();
  });

  test('selecting status and tab notifies listeners', () {
    int notifications = 0;
    viewModel.addListener(() => notifications++);

    viewModel.selectStatus(
      const TaskStatus(id: 'in-review', name: 'In Review', order: 2),
    );
    viewModel.selectTab(HomeTab.team);

    expect(viewModel.selectedStatusId, 'in-review');
    expect(viewModel.selectedTab, HomeTab.team);
    expect(notifications, 2);
  });
}
