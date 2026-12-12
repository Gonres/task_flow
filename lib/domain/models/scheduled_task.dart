import 'task.dart';
import 'task_occurrence.dart';

/// A task as it appears on one day of the board or calendar: the task itself
/// and its occurrence on that day.
class const ScheduledTask({required this.task, required this.occurrence}) {
  final Task task;
  final TaskOccurrence occurrence;
}
