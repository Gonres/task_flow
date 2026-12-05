import 'task_status.dart';

/// Built-in statuses every team starts with: To Do, In Progress and
/// Completed. Custom statuses are added between them by the team.
const List<TaskStatus> defaultTaskStatuses = <TaskStatus>[
  TaskStatus(id: 'to-do', name: 'To Do', order: 0, isDefault: true),
  TaskStatus(id: 'in-progress', name: 'In Progress', order: 1, isDefault: true),
  TaskStatus(
    id: 'completed',
    name: 'Completed',
    order: 2,
    isDone: true,
    isDefault: true,
  ),
];
