import '../models/default_task_statuses.dart';
import '../models/scheduled_task.dart';
import '../models/task.dart';
import '../models/task_occurrence.dart';
import 'recurs_on.dart';

/// Returns the tasks scheduled on [date], highest priority first and then by
/// title. Combines the stored [occurrences] on that day with the days of
/// recurring [tasks] that have no stored occurrence yet; those start in the
/// first default status. Occurrences on other days or of tasks missing from
/// [tasks] are skipped.
List<ScheduledTask> scheduleDay({
  required DateTime date,
  required Iterable<Task> tasks,
  required Iterable<TaskOccurrence> occurrences,
}) {
  final Map<String, Task> tasksById = <String, Task>{
    for (final Task task in tasks) task.id: task,
  };
  final List<ScheduledTask> scheduled = <ScheduledTask>[];
  for (final TaskOccurrence occurrence in occurrences) {
    if (occurrence.date != date) {
      continue;
    }
    final Task? task = tasksById.remove(occurrence.taskId);
    if (task != null) {
      scheduled.add(ScheduledTask(task: task, occurrence: occurrence));
    }
  }
  for (final Task task in tasksById.values) {
    if (recursOn(task, date)) {
      scheduled.add(_unstartedDay(task, date));
    }
  }
  scheduled.sort(_compareByPriorityThenTitle);
  return scheduled;
}

/// A recurring [task]'s day that nobody has worked on yet.
ScheduledTask _unstartedDay(Task task, DateTime date) {
  return ScheduledTask(
    task: task,
    occurrence: TaskOccurrence(
      taskId: task.id,
      date: date,
      statusId: defaultTaskStatuses.first.id,
    ),
  );
}

/// Orders higher priorities first, then titles alphabetically, so that the
/// most urgent work tops each column.
int _compareByPriorityThenTitle(ScheduledTask a, ScheduledTask b) {
  final int byPriority = b.task.priority.index - a.task.priority.index;
  if (byPriority != 0) {
    return byPriority;
  }
  return a.task.title.compareTo(b.task.title);
}
