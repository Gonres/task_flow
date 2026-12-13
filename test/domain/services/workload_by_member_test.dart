import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/scheduled_task.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_occurrence.dart';
import 'package:task_flow/domain/models/workload.dart';
import 'package:task_flow/domain/services/workload_by_member.dart';

ScheduledTask _scheduled(
  String id,
  int minutes,
  List<String> who,
  String status,
) {
  return ScheduledTask(
    task: Task(
      id: id,
      title: id,
      priority: Priority.low,
      estimatedMinutes: minutes,
      assigneeIds: who,
      startDate: DateTime(2026, 3, 12),
      createdById: 'u',
      createdAt: DateTime(2026, 3, 12),
    ),
    occurrence: TaskOccurrence(
      taskId: id,
      date: DateTime(2026, 3, 12),
      statusId: status,
    ),
  );
}

void main() {
  test('adds up unfinished tasks per assignee', () {
    final Map<String, Workload> workloads = workloadByMember(
      <ScheduledTask>[
        _scheduled('a', 30, <String>['ana', 'bo'], 'to-do'),
        _scheduled('b', 90, <String>['ana'], 'in-progress'),
        _scheduled('c', 60, <String>['ana'], 'completed'),
      ],
      <String>{'completed'},
    );

    expect(workloads['ana']?.taskCount, 2);
    expect(workloads['ana']?.minutes, 120);
    expect(workloads['bo']?.taskCount, 1);
    expect(workloads['bo']?.minutes, 30);
  });
}
