import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_occurrence.dart';
import 'package:task_flow/domain/services/schedule_backlog.dart';

/// Thursday 12 March 2026.
final DateTime _today = DateTime(2026, 3, 12);

Task _task(String id, {RecurrenceFrequency? recurrence, DateTime? start}) {
  return Task(
    id: id,
    title: id,
    priority: Priority.medium,
    estimatedMinutes: 30,
    recurrence: recurrence,
    startDate: start ?? DateTime(2026, 3, 2),
    createdById: 'u',
    createdAt: DateTime(2026, 3),
  );
}

TaskOccurrence _occurrence(String taskId, DateTime date, String statusId) {
  return TaskOccurrence(taskId: taskId, date: date, statusId: statusId);
}

/// Maps each task id to the day and status it is listed with.
Map<String, String> _days(List<ScheduledTask> backlog) {
  return <String, String>{
    for (final ScheduledTask s in backlog)
      s.task.id: '${s.occurrence.date.day} ${s.occurrence.statusId}',
  };
}

void main() {
  test('lists a one-time task on its stored day, also a past one', () {
    final List<ScheduledTask> backlog = scheduleBacklog(
      tasks: <Task>[_task('done'), _task('next')],
      occurrences: <TaskOccurrence>[
        _occurrence('done', DateTime(2026, 3, 5), 'completed'),
        _occurrence('next', DateTime(2026, 3, 20), 'in-progress'),
      ],
      today: _today,
    );

    expect(_days(backlog), <String, String>{
      'done': '5 completed',
      'next': '20 in-progress',
    });
  });

  test('lists a recurring task on its next day from today on', () {
    final List<ScheduledTask> backlog = scheduleBacklog(
      tasks: <Task>[
        // Started on Monday 2 March, so it next repeats on Monday 16.
        _task('weekly', recurrence: RecurrenceFrequency.weekly),
        _task('daily', recurrence: RecurrenceFrequency.daily),
        _task(
          'later',
          recurrence: RecurrenceFrequency.daily,
          start: DateTime(2026, 4),
        ),
      ],
      occurrences: <TaskOccurrence>[
        // A missed earlier day doesn't change which day is next.
        _occurrence('daily', DateTime(2026, 3, 11), 'to-do'),
      ],
      today: _today,
    );

    expect(_days(backlog), <String, String>{
      'weekly': '16 to-do',
      'daily': '12 to-do',
      'later': '1 to-do',
    });
  });

  test("keeps the status already stored for a recurring task's next day", () {
    final List<ScheduledTask> backlog = scheduleBacklog(
      tasks: <Task>[_task('daily', recurrence: RecurrenceFrequency.daily)],
      occurrences: <TaskOccurrence>[
        _occurrence('daily', _today, 'in-progress'),
      ],
      today: _today,
    );

    expect(_days(backlog), <String, String>{'daily': '12 in-progress'});
  });

  test('leaves out a one-time task without a stored day', () {
    final List<ScheduledTask> backlog = scheduleBacklog(
      tasks: <Task>[_task('orphan')],
      occurrences: const <TaskOccurrence>[],
      today: _today,
    );

    expect(backlog, isEmpty);
  });
}
