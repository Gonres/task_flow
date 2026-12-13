import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/task_filter.dart';

Task _task({
  String title = 'Fix calendar drag',
  String description = 'Safari only',
  Priority priority = Priority.medium,
  List<String> assigneeIds = const <String>['user-1'],
  String? projectId = 'p-web',
  String? typeId = 'bug',
}) {
  return Task(
    id: 't',
    title: title,
    description: description,
    priority: priority,
    estimatedMinutes: 30,
    assigneeIds: assigneeIds,
    projectId: projectId,
    typeId: typeId,
    startDate: DateTime(2026, 3, 12),
    createdById: 'user-1',
    createdAt: DateTime(2026, 3, 12),
  );
}

void main() {
  test('an empty filter matches everything and is inactive', () {
    const TaskFilter filter = TaskFilter();
    expect(filter.isActive, isFalse);
    expect(filter.matches(_task()), isTrue);
  });

  test('the keyword searches title and description, ignoring case', () {
    expect(const TaskFilter(query: 'CALENDAR').matches(_task()), isTrue);
    expect(const TaskFilter(query: ' safari ').matches(_task()), isTrue);
    expect(const TaskFilter(query: 'backlog').matches(_task()), isFalse);
    expect(const TaskFilter(query: '   ').isActive, isFalse);
  });

  test('the assignee must be among the assignees', () {
    expect(const TaskFilter(assigneeId: 'user-1').matches(_task()), isTrue);
    expect(const TaskFilter(assigneeId: 'user-2').matches(_task()), isFalse);
  });

  test('the priority must be one of the chosen ones', () {
    const TaskFilter urgent = TaskFilter(
      priorities: <Priority>{Priority.medium, Priority.high},
    );
    expect(urgent.matches(_task()), isTrue);
    expect(urgent.matches(_task(priority: Priority.low)), isFalse);
  });

  test('the project must be the chosen one', () {
    const TaskFilter web = TaskFilter(projectId: 'p-web');
    expect(web.isActive, isTrue);
    expect(web.matches(_task()), isTrue);
    expect(web.matches(_task(projectId: 'p-api')), isFalse);
    expect(web.matches(_task(projectId: null)), isFalse);
  });

  test('the type must be the chosen one', () {
    const TaskFilter bugs = TaskFilter(typeId: 'bug');
    expect(bugs.isActive, isTrue);
    expect(bugs.matches(_task()), isTrue);
    expect(bugs.matches(_task(typeId: 'feature')), isFalse);
    expect(bugs.matches(_task(typeId: null)), isFalse);
  });

  test('all criteria must match together', () {
    const TaskFilter filter = TaskFilter(
      query: 'calendar',
      assigneeId: 'user-2',
    );
    expect(filter.matches(_task()), isFalse);
  });
}
