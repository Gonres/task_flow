/// One step of a task (UC-05) with its own completion state, so that
/// progress such as "2 of 4" shows before the task itself is finished.
class const Subtask({
  required this.id,
  required this.taskId,
  required this.title,
  this.isDone = false,
}) {
  final String id;
  final String taskId;
  final String title;
  final bool isDone;
}
