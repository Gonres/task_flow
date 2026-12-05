/// One scheduled day of a task. A one-time task has a single occurrence that
/// moves forward when missed; a recurring task has one per repetition, each
/// with its own status, so missing one day doesn't affect the others.
class const TaskOccurrence({
  required this.id,
  required this.taskId,
  required this.date,
  required this.statusId,
}) {
  final String id;
  final String taskId;

  /// Day the work is scheduled for, without time of day.
  final DateTime date;

  /// Id of the occurrence's task status, which sets its Kanban column.
  final String statusId;
}
