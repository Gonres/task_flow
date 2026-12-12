import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/default_task_statuses.dart';
import 'package:task_flow/domain/models/task_status.dart';
import 'package:task_flow/domain/services/order_for_new_status.dart';

void main() {
  test('goes between the last open status and the first finished one', () {
    expect(orderForNewStatus(defaultTaskStatuses), 25);
  });

  test('keeps halving the gap for further statuses', () {
    final List<TaskStatus> statuses = <TaskStatus>[
      ...defaultTaskStatuses.take(2),
      const TaskStatus(id: 'review', name: 'In Review', order: 25),
      defaultTaskStatuses.last,
    ];
    expect(orderForNewStatus(statuses), 27);
  });

  test('goes to the end when there is no gap or no finished status', () {
    expect(
      orderForNewStatus(const <TaskStatus>[
        TaskStatus(id: 'a', name: 'A', order: 10),
        TaskStatus(id: 'b', name: 'B', order: 11, isDone: true),
      ]),
      21,
    );
    expect(
      orderForNewStatus(const <TaskStatus>[
        TaskStatus(id: 'a', name: 'A', order: 10),
      ]),
      20,
    );
    expect(orderForNewStatus(const <TaskStatus>[]), 10);
  });
}
