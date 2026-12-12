/// One scheduled day of a task. A one-time task has a single stored
/// occurrence that moves forward when missed. Days of a recurring task are
/// calculated from its pattern and stored only once their status changes, so
/// each day keeps its own status and missing one doesn't affect the others.
class const TaskOccurrence({
  required this.taskId,
  required this.date,
  required this.statusId,
}) {
  final String taskId;

  /// Day the work is scheduled for, without time of day.
  final DateTime date;

  /// Id of the occurrence's task status, which sets its Kanban column.
  final String statusId;
}
