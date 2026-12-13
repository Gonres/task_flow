import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/progress.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_occurrence.dart';
import 'package:task_flow/domain/services/progress_of.dart';

ScheduledTask _day(String statusId, int day) {
  return ScheduledTask(
    task: Task(
      id: 'daily',
      title: 'Standup',
      priority: Priority.low,
      estimatedMinutes: 15,
      startDate: DateTime(2026, 3, 9),
      createdById: 'u',
      createdAt: DateTime(2026, 3),
    ),
    occurrence: TaskOccurrence(
      taskId: 'daily',
      date: DateTime(2026, 3, day),
      statusId: statusId,
    ),
  );
}

void main() {
  test('counts every day of a task on its own', () {
    final Progress progress = progressOf(
      <ScheduledTask>[
        _day('completed', 9),
        _day('to-do', 10),
        _day('done-custom', 11),
      ],
      <String>{'completed', 'done-custom'},
    );

    expect(progress.done, 2);
    expect(progress.total, 3);
    expect(progress.fraction, closeTo(2 / 3, 0.001));
  });

  test('is empty without tasks', () {
    final Progress progress = progressOf(const <ScheduledTask>[], <String>{});

    expect(progress.total, 0);
    expect(progress.fraction, 0);
  });
}
