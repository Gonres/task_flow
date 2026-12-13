import 'priority.dart';
import 'task.dart';

/// Criteria for narrowing the shown tasks (UC-08): a keyword, an assignee,
/// a project, a task type and priorities. Empty criteria match every task.
class const TaskFilter({
  this.query = '',
  this.assigneeId,
  this.projectId,
  this.typeId,
  this.priorities = const <Priority>{},
}) {
  /// Text to look for in the title or description, ignoring case.
  final String query;

  /// Only tasks assigned to this member, or any task when null.
  final String? assigneeId;

  /// Only tasks in this project, or tasks of any project when null.
  final String? projectId;

  /// Only tasks of this type, or tasks of any type when null.
  final String? typeId;

  /// Only tasks with one of these priorities, or any priority when empty.
  final Set<Priority> priorities;

  /// Whether any criterion is set, so that screens can offer to clear them.
  bool get isActive {
    return query.trim().isNotEmpty ||
        assigneeId != null ||
        projectId != null ||
        typeId != null ||
        priorities.isNotEmpty;
  }

  /// Whether [task] meets every criterion.
  bool matches(Task task) {
    final String needle = query.trim().toLowerCase();
    if (needle.isNotEmpty &&
        !task.title.toLowerCase().contains(needle) &&
        !task.description.toLowerCase().contains(needle)) {
      return false;
    }
    if (assigneeId != null && !task.assigneeIds.contains(assigneeId)) {
      return false;
    }
    if (projectId != null && task.projectId != projectId) {
      return false;
    }
    if (typeId != null && task.typeId != typeId) {
      return false;
    }
    return priorities.isEmpty || priorities.contains(task.priority);
  }
}
