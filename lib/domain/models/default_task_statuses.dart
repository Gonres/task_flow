import 'task_status.dart';

/// Built-in statuses every team starts with: To Do, In Progress and
/// Completed. Their orders leave gaps so that custom statuses, such as "In
/// Review" at 25, fit between them.
const List<TaskStatus> defaultTaskStatuses = <TaskStatus>[
  TaskStatus(id: 'to-do', name: 'To Do', order: 10, isDefault: true),
  TaskStatus(
    id: 'in-progress',
    name: 'In Progress',
    order: 20,
    isDefault: true,
  ),
  TaskStatus(
    id: 'completed',
    name: 'Completed',
    order: 30,
    isDone: true,
    isDefault: true,
  ),
];
