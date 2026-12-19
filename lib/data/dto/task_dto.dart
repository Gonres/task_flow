/// A stored task with the ids of its assignees, in storage-neutral Dart
/// types. Each DAO parses its own rows into it.
class const TaskDto({
  required this.id,
  required this.title,
  required this.description,
  required this.priority,
  required this.estimatedMinutes,
  required this.typeId,
  required this.projectId,
  required this.assigneeIds,
  required this.recurrence,
  required this.startDate,
  required this.createdBy,
  required this.createdAt,
  this.escalatedOn,
  this.escalatedFromDate,
  this.escalatedFromPriority,
}) {
  final String id;
  final String title;
  final String description;

  /// Name of a `Priority` value, such as `high`.
  final String priority;
  final int estimatedMinutes;
  final String? typeId;
  final String? projectId;
  final List<String> assigneeIds;

  /// Name of a `RecurrenceFrequency` value, or null for a one-time task.
  final String? recurrence;
  final DateTime startDate;
  final String createdBy;
  final DateTime createdAt;

  /// Day the end-of-day rule last moved the task to, or null when it never
  /// did. Set together with [escalatedFromDate] and [escalatedFromPriority].
  final DateTime? escalatedOn;
  final DateTime? escalatedFromDate;
  final String? escalatedFromPriority;
}
