import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/repository_exception.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/calendar/view_model/calendar_mode.dart';
import 'package:task_flow/ui/calendar/view_model/calendar_view_model.dart';
import 'package:task_flow/ui/task_filter/view_model/task_filter_view_model.dart';

/// Thursday 12 March 2026.
final DateTime _today = DateTime(2026, 3, 12);

TaskDraft _draft(String title, DateTime day, {RecurrenceFrequency? every}) {
  return TaskDraft(
    title: title,
    priority: Priority.medium,
    estimatedMinutes: 30,
    recurrence: every,
    startDate: day,
  );
}

List<String> _titles(List<ScheduledTask> tasks) {
  return tasks.map((ScheduledTask s) => s.task.title).toList();
}

/// Repository whose calendar tasks fail to load, like Supabase offline.
class _OfflineRepository extends FakeTaskRepository {
  @override
  Stream<List<ScheduledTask>> streamScheduledTasksBetween({
    required DateTime first,
    required DateTime last,
  }) {
    return Stream<List<ScheduledTask>>.error(
      const RepositoryException('Can’t reach the server.'),
    );
  }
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
  late CalendarViewModel viewModel;

  setUp(() async {
    repository = FakeTaskRepository();
    viewModel = CalendarViewModel(
      taskRepository: repository,
      filterViewModel: _filter(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: _today,
    );
    await pumpEventQueue();
  });

  tearDown(() => viewModel.dispose());

  test('starts on the current week from Monday to Sunday', () {
    expect(viewModel.mode, CalendarMode.week);
    expect(viewModel.title, '9 – 15 March');
    expect(viewModel.visibleDays.first, DateTime(2026, 3, 9));
    expect(viewModel.visibleDays.last, DateTime(2026, 3, 15));
  });

  test('day view loads its whole week for the strip of dots', () async {
    await repository.createTask(_draft('Demo', DateTime(2026, 3, 14)));
    viewModel.selectMode(CalendarMode.day);
    await pumpEventQueue();

    expect(viewModel.visibleDays, <DateTime>[_today]);
    expect(viewModel.selectedWeek.first, DateTime(2026, 3, 9));
    expect(viewModel.selectedWeek.last, DateTime(2026, 3, 15));
    expect(_titles(viewModel.tasksOn(DateTime(2026, 3, 14))), <String>['Demo']);
  });

  test('knows whether today is in view', () {
    expect(viewModel.isShowingToday, isTrue);

    viewModel.showNext();
    expect(viewModel.isShowingToday, isFalse);

    viewModel.showToday();
    expect(viewModel.isShowingToday, isTrue);
  });

  test('month mode covers full weeks around the month', () {
    viewModel.selectMode(CalendarMode.month);

    expect(viewModel.title, 'March');
    expect(viewModel.visibleDays.first, DateTime(2026, 2, 23));
    expect(viewModel.visibleDays.last, DateTime(2026, 4, 5));
    expect(viewModel.visibleDays.length % 7, 0);
    expect(viewModel.isInSelectedMonth(DateTime(2026, 2, 28)), isFalse);
  });

  test('pages by day, week and month', () {
    viewModel.selectMode(CalendarMode.day);
    viewModel.showNext();
    expect(viewModel.title, 'Friday, 13 March');

    viewModel.selectMode(CalendarMode.week);
    viewModel.showPrevious();
    expect(viewModel.title, '2 – 8 March');

    viewModel
      ..selectDate(DateTime(2026, 1, 31))
      ..selectMode(CalendarMode.month)
      ..showNext();
    expect(viewModel.selectedDate, DateTime(2026, 2, 28));

    viewModel.showToday();
    expect(viewModel.selectedDate, _today);
  });

  test('names both months for a week across two', () {
    viewModel.selectDate(DateTime(2026, 4, 2));
    expect(viewModel.title, '30 March – 5 April');
  });

  test('adds the year only outside the current one', () {
    viewModel
      ..selectDate(DateTime(2027, 1, 14))
      ..selectMode(CalendarMode.month);
    expect(viewModel.title, 'January 2027');

    viewModel.selectMode(CalendarMode.day);
    expect(viewModel.title, 'Thursday, 14 January 2027');

    viewModel
      ..selectDate(DateTime(2026, 12, 30))
      ..selectMode(CalendarMode.week);
    expect(viewModel.title, '28 December 2026 – 3 January 2027');
  });

  test('shows the tasks of each visible day, recurring ones too', () async {
    await repository.createTask(_draft('Demo', DateTime(2026, 3, 10)));
    await repository.createTask(
      _draft('Standup', _today, every: RecurrenceFrequency.daily),
    );
    await pumpEventQueue();

    expect(_titles(viewModel.tasksOn(DateTime(2026, 3, 10))), <String>['Demo']);
    expect(_titles(viewModel.tasksOn(_today)), <String>['Standup']);
    expect(_titles(viewModel.tasksOn(DateTime(2026, 3, 15))), <String>[
      'Standup',
    ]);
  });

  test('moves a one-time task to another day', () async {
    await repository.createTask(_draft('Demo', _today));
    await pumpEventQueue();

    final String? error = await viewModel.moveTask(
      viewModel.tasksOn(_today).single,
      DateTime(2026, 3, 14, 18),
    );
    await pumpEventQueue();

    expect(error, isNull);
    expect(viewModel.tasksOn(_today), isEmpty);
    expect(_titles(viewModel.tasksOn(DateTime(2026, 3, 14))), <String>['Demo']);
  });

  test('refuses to move a recurring task', () async {
    await repository.createTask(
      _draft('Standup', _today, every: RecurrenceFrequency.daily),
    );
    await pumpEventQueue();
    final ScheduledTask standup = viewModel.tasksOn(_today).single;

    expect(viewModel.cannotMoveReason(standup), isNotNull);
    expect(
      await viewModel.moveTask(standup, DateTime(2026, 3, 14)),
      viewModel.cannotMoveReason(standup),
    );
    await pumpEventQueue();
    expect(_titles(viewModel.tasksOn(_today)), <String>['Standup']);
  });

  test('knows the tasks are loaded only after they arrive', () async {
    final CalendarViewModel fresh = CalendarViewModel(
      taskRepository: _OfflineRepository(),
      filterViewModel: _filter(),
      user: const User(id: 'user-1', email: 'a@b.c', name: 'Aisha'),
      today: _today,
    );
    expect(viewModel.hasLoadedTasks, isTrue);

    await pumpEventQueue();

    expect(fresh.hasLoadedTasks, isFalse);
    expect(fresh.loadError, 'Can’t reach the server.');
    expect(fresh.visibleDays, hasLength(7));
    fresh.dispose();
  });
}
