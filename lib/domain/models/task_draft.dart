import 'priority.dart';
import 'recurrence_frequency.dart';

/// The fields of a new task as entered by the user. The backend adds the id,
/// author and creation time when it stores the task.
class const TaskDraft({
  required this.title,
  this.description = '',
  required this.priority,
  required this.estimatedMinutes,
  this.typeId,
  this.projectId,
  this.assigneeIds = const <String>[],
  this.recurrence,
  required this.startDate,
}) {
  final String title;
  final String description;
  final Priority priority;
  final int estimatedMinutes;
  final String? typeId;
  final String? projectId;
  final List<String> assigneeIds;

  /// How often the task repeats; null for a one-time task.
  final RecurrenceFrequency? recurrence;

  /// Day of the one-time task, or first day of a recurring one.
  final DateTime startDate;
}
