/// A stored day of a task with its status, in storage-neutral Dart types.
/// Each DAO parses its own rows into it.
class const TaskOccurrenceDto({
  required this.taskId,
  required this.date,
  required this.statusId,
}) {
  final String taskId;

  /// Day without time of day.
  final DateTime date;
  final String statusId;
}
