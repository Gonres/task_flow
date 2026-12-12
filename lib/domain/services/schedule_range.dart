import '../models/scheduled_task.dart';
import '../models/task.dart';
import '../models/task_occurrence.dart';
import 'schedule_day.dart';

/// Returns the tasks scheduled on each day from [first] to [last] inclusive,
/// day by day and within a day highest priority first, using the same rules
/// as `scheduleDay`. Both dates must be without time of day.
List<ScheduledTask> scheduleRange({
  required DateTime first,
  required DateTime last,
  required Iterable<Task> tasks,
  required Iterable<TaskOccurrence> occurrences,
}) {
  final List<Task> taskList = tasks.toList();
  final List<TaskOccurrence> occurrenceList = occurrences.toList();
  final List<ScheduledTask> scheduled = <ScheduledTask>[];
  for (
    DateTime day = first;
    !day.isAfter(last);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    scheduled.addAll(
      scheduleDay(date: day, tasks: taskList, occurrences: occurrenceList),
    );
  }
  return scheduled;
}
