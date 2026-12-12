import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/recurrence_frequency.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_occurrence.dart';
import 'package:task_flow/domain/services/schedule_range.dart';

void main() {
  test('lists each day in order with its own tasks', () {
    final Task weekly = Task(
      id: 'weekly',
      title: 'Weekly backup check',
      priority: Priority.low,
      estimatedMinutes: 30,
      recurrence: RecurrenceFrequency.weekly,
      startDate: DateTime(2026, 3, 2),
      createdById: 'u',
      createdAt: DateTime(2026, 3),
    );
    final Task demo = Task(
      id: 'demo',
      title: 'Demo',
      priority: Priority.high,
      estimatedMinutes: 60,
      startDate: DateTime(2026, 3, 10),
      createdById: 'u',
      createdAt: DateTime(2026, 3),
    );

    final List<ScheduledTask> range = scheduleRange(
      first: DateTime(2026, 3, 8),
      last: DateTime(2026, 3, 16),
      tasks: <Task>[weekly, demo],
      occurrences: <TaskOccurrence>[
        TaskOccurrence(
          taskId: 'demo',
          date: DateTime(2026, 3, 10),
          statusId: 'to-do',
        ),
      ],
    );

    expect(
      range.map((ScheduledTask s) => '${s.occurrence.date.day} ${s.task.id}'),
      <String>['9 weekly', '10 demo', '16 weekly'],
    );
  });
}
