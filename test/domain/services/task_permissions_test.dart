import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/task.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/domain/models/user_role.dart';
import 'package:task_flow/domain/services/task_permissions.dart';

void main() {
  final Task task = Task(
    id: 't',
    title: 'Demo',
    priority: Priority.medium,
    estimatedMinutes: 30,
    assigneeIds: const <String>['assignee'],
    startDate: DateTime(2026, 3, 12),
    createdById: 'creator',
    createdAt: DateTime(2026, 3, 12),
  );
  User member(String id, {UserRole role = UserRole.member}) {
    return User(id: id, email: '$id@x.io', name: id, role: role);
  }

  test('creators, assignees and admins may edit; others may not', () {
    expect(canEditTask(task, member('creator')), isTrue);
    expect(canEditTask(task, member('assignee')), isTrue);
    expect(canEditTask(task, member('boss', role: UserRole.admin)), isTrue);
    expect(canEditTask(task, member('someone')), isFalse);
  });

  test('only creators and admins may delete', () {
    expect(canDeleteTask(task, member('creator')), isTrue);
    expect(canDeleteTask(task, member('boss', role: UserRole.admin)), isTrue);
    expect(canDeleteTask(task, member('assignee')), isFalse);
  });
}
