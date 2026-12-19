import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_draft.dart';

/// TC-06: unfinished one-time tasks move to the next day one priority level
/// higher, while recurring tasks stay isolated (REQ-F03, REQ-F04, REQ-NF02).
void main() {
  final DateTime monday = DateTime(2026, 12, 7);
  final DateTime tuesday = DateTime(2026, 12, 8);
  final DateTime thursday = DateTime(2026, 12, 10);
  late FakeTaskRepository repository;

  setUp(() => repository = FakeTaskRepository());

  Future<Task> create(
    String title,
    Priority priority, {
    RecurrenceFrequency? recurrence,
  }) {
    return repository.createTask(
      TaskDraft(
        title: title,
        priority: priority,
        estimatedMinutes: 30,
        recurrence: recurrence,
        startDate: monday,
      ),
    );
  }

  Future<List<ScheduledTask>> day(DateTime date) {
    return repository.streamScheduledTasks(date).first;
  }

  test('moves unfinished tasks to the next day and raises them', () async {
    await create('Low task', Priority.low);
    await create('Medium task', Priority.medium);
    await create('High task', Priority.high);

    expect(await repository.processOverdueTasks(tuesday), 3);

    expect(await day(monday), isEmpty);
    final Map<String, Task> moved = <String, Task>{
      for (final ScheduledTask s in await day(tuesday)) s.task.title: s.task,
    };
    expect(moved['Low task']?.priority, Priority.medium);
    expect(moved['Medium task']?.priority, Priority.high);
    expect(moved['High task']?.priority, Priority.high);
    expect(moved['Low task']?.escalation?.fromDate, monday);
    expect(moved['Low task']?.escalation?.toDate, tuesday);
    expect(moved['Low task']?.escalation?.previousPriority, Priority.low);
  });

  test('leaves finished tasks on their day', () async {
    final Task done = await create('Done', Priority.low);
    await repository.updateOccurrenceStatus(
      taskId: done.id,
      date: monday,
      statusId: 'completed',
    );

    expect(await repository.processOverdueTasks(tuesday), 0);
    expect((await day(monday)).single.task.priority, Priority.low);
  });

  test('leaves recurring tasks alone; the missed day stays open', () async {
    await create(
      'Standup',
      Priority.low,
      recurrence: RecurrenceFrequency.daily,
    );

    expect(await repository.processOverdueTasks(tuesday), 0);

    final ScheduledTask missed = (await day(monday)).single;
    expect(missed.occurrence.statusId, 'to-do');
    expect((await day(tuesday)).single.task.priority, Priority.low);
  });

  test('running twice changes nothing more', () async {
    await create('Low task', Priority.low);

    await repository.processOverdueTasks(tuesday);
    expect(await repository.processOverdueTasks(tuesday), 0);

    expect((await day(tuesday)).single.task.priority, Priority.medium);
  });

  test('catches up one level per missed day', () async {
    await create('Low task', Priority.low);

    await repository.processOverdueTasks(thursday);

    final Task task = (await day(thursday)).single.task;
    expect(task.priority, Priority.high);
    expect(task.escalation?.fromDate, monday);
  });
}
