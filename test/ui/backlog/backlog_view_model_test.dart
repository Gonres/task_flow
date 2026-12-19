import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/backlog/view_model/backlog_view_model.dart';
import 'package:task_flow/ui/task_filter/view_model/task_filter_view_model.dart';

/// Thursday 12 March 2026.
final DateTime _today = DateTime(2026, 3, 12);

const User _user = User(id: 'user-1', email: 'a@b.c', name: 'Aisha');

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

void main() {
  late FakeTaskRepository repository;
  late TaskFilterViewModel filter;
  late BacklogViewModel viewModel;

  setUp(() {
    repository = FakeTaskRepository();
    filter = TaskFilterViewModel(
      memberRepository: FakeMemberRepository(),
      projectRepository: FakeProjectRepository(),
      taskRepository: repository,
      user: _user,
    );
    viewModel = BacklogViewModel(
      taskRepository: repository,
      filterViewModel: filter,
      user: _user,
      today: DateTime(2026, 3, 12, 9, 41),
    );
  });

  tearDown(() {
    viewModel.dispose();
    filter.dispose();
  });

  test('loads an empty backlog with completed tasks folded away', () async {
    await pumpEventQueue();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.hasTasks, isFalse);
    expect(viewModel.showsCompleted, isFalse);
  });

  test('splits tasks into scheduled, recurring and completed', () async {
    await repository.createTask(_draft('Write docs'));
    await repository.createTask(
      _draft('Standup', recurrence: RecurrenceFrequency.daily),
    );
    final Task done = await repository.createTask(_draft('Fix login'));
    await repository.updateOccurrenceStatus(
      taskId: done.id,
      date: _today,
      statusId: 'completed',
    );
    await pumpEventQueue();

    expect(_titles(viewModel.scheduledTasks), <String>['Write docs']);
    expect(_titles(viewModel.recurringTasks), <String>['Standup']);
    expect(_titles(viewModel.completedTasks), <String>['Fix login']);
  });

  test('orders scheduled tasks by day, then by priority', () async {
    await repository.createTask(
      _draft(
        'Later',
        priority: Priority.high,
        startDate: DateTime(2026, 3, 20),
      ),
    );
    await repository.createTask(_draft('Low today', priority: Priority.low));
    await repository.createTask(_draft('High today', priority: Priority.high));
    await pumpEventQueue();

    expect(_titles(viewModel.scheduledTasks), <String>[
      'High today',
      'Low today',
      'Later',
    ]);
  });

  test('shows only tasks matching the shared filter', () async {
    await repository.createTask(_draft('Write docs'));
    await repository.createTask(_draft('Fix login'));
    await pumpEventQueue();

    filter.setQuery('login');

    expect(_titles(viewModel.scheduledTasks), <String>['Fix login']);
    expect(viewModel.hasTasks, isTrue);

    filter.setQuery('nothing like this');

    expect(viewModel.hasMatchingTasks, isFalse);
  });

  test('notes the day, the status once started, and the next repeat', () async {
    final Task started = await repository.createTask(
      _draft('Started', startDate: DateTime(2026, 3, 13)),
    );
    await repository.updateOccurrenceStatus(
      taskId: started.id,
      date: DateTime(2026, 3, 13),
      statusId: 'in-progress',
    );
    await repository.createTask(
      _draft('Next week', startDate: DateTime(2026, 3, 17)),
    );
    await repository.createTask(
      _draft('Standup', recurrence: RecurrenceFrequency.daily),
    );
    await pumpEventQueue();

    expect(viewModel.scheduledTasks.map(viewModel.scheduleNote), <String>[
      'Tomorrow · In Progress',
      'Tue 17 Mar',
    ]);
    expect(
      viewModel.scheduleNote(viewModel.recurringTasks.single),
      'Next: Today',
    );
  });

  test('toggles whether completed tasks are listed', () {
    viewModel.toggleCompleted();
    expect(viewModel.showsCompleted, isTrue);

    viewModel.toggleCompleted();
    expect(viewModel.showsCompleted, isFalse);
  });
}
