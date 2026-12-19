import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task_draft.dart';

final DateTime _monday = DateTime(2026, 12, 7);
final DateTime _tuesday = DateTime(2026, 12, 8);

/// A draft starting on Monday with [title], [priority] and [recurrence].
TaskDraft _draft(
  String title, {
  Priority priority = Priority.medium,
  RecurrenceFrequency? recurrence,
}) {
  return TaskDraft(
    title: title,
    priority: priority,
    estimatedMinutes: 30,
    recurrence: recurrence,
    startDate: _monday,
  );
}

/// Titles and status ids of the tasks the repository shows on [date].
Future<List<String>> _day(FakeTaskRepository repository, DateTime date) async {
  final List<ScheduledTask> tasks = await repository
      .streamScheduledTasks(date)
      .first;
  return tasks.map((ScheduledTask scheduled) {
    return '${scheduled.task.title}: ${scheduled.occurrence.statusId}';
  }).toList();
}

void main() {
  test('one-time tasks appear only on their start date', () async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await repository.createTask(_draft('Write tests'));

    expect(await _day(repository, _monday), <String>['Write tests: to-do']);
    expect(await _day(repository, _tuesday), isEmpty);
  });

  test('tasks are ordered by priority, then title', () async {
    final FakeTaskRepository repository = FakeTaskRepository();
    await repository.createTask(_draft('B', priority: Priority.low));
    await repository.createTask(_draft('C', priority: Priority.high));
    await repository.createTask(_draft('A', priority: Priority.low));

    expect(await _day(repository, _monday), <String>[
      'C: to-do',
      'A: to-do',
      'B: to-do',
    ]);
  });

  test('each day of a recurring task keeps its own status', () async {
    final FakeTaskRepository repository = FakeTaskRepository();
    final String id = (await repository.createTask(
      _draft('Standup', recurrence: RecurrenceFrequency.daily),
    )).id;

    await repository.updateOccurrenceStatus(
      taskId: id,
      date: _monday,
      statusId: 'completed',
    );

    expect(await _day(repository, _monday), <String>['Standup: completed']);
    expect(await _day(repository, _tuesday), <String>['Standup: to-do']);
  });

  test('the day stream emits again after a change', () async {
    final FakeTaskRepository repository = FakeTaskRepository();
    final Future<List<List<ScheduledTask>>> emissions = repository
        .streamScheduledTasks(_monday)
        .take(2)
        .toList();

    await Future<void>.delayed(Duration.zero);
    await repository.createTask(_draft('New'));

    final List<List<ScheduledTask>> days = await emissions;
    expect(days.first, isEmpty);
    expect(days.last.single.task.title, 'New');
  });
}
