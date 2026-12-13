import '../models/default_task_statuses.dart';
import '../models/scheduled_task.dart';
import '../models/task.dart';
import '../models/task_occurrence.dart';
import 'recurs_on.dart';

/// How far ahead to look for a recurring task's next day. A monthly task on
/// the 31st skips months without one, so a few months are always enough;
/// a year leaves room for any pattern.
const int _maxDaysAhead = 366;

/// Returns every task in [tasks] once, for the backlog (UC-01): a one-time
/// task with its stored occurrence, wherever that day is, and a recurring
/// task with its next day on or after [today], in the status stored for
/// that day or the first default one. Tasks without such a day are left
/// out. [today] must be without time of day.
List<ScheduledTask> scheduleBacklog({
  required Iterable<Task> tasks,
  required Iterable<TaskOccurrence> occurrences,
  required DateTime today,
}) {
  final Map<String, List<TaskOccurrence>> occurrencesByTask =
      <String, List<TaskOccurrence>>{};
  for (final TaskOccurrence occurrence in occurrences) {
    occurrencesByTask
        .putIfAbsent(occurrence.taskId, () => <TaskOccurrence>[])
        .add(occurrence);
  }
  final List<ScheduledTask> backlog = <ScheduledTask>[];
  for (final Task task in tasks) {
    final List<TaskOccurrence> stored =
        occurrencesByTask[task.id] ?? const <TaskOccurrence>[];
    final TaskOccurrence? occurrence = task.isRecurring
        ? _nextRecurringDay(task, stored, today)
        : _latest(stored);
    if (occurrence != null) {
      backlog.add(ScheduledTask(task: task, occurrence: occurrence));
    }
  }
  return backlog;
}

/// The last of [stored], or null when there is none. A one-time task has a
/// single occurrence; taking the latest keeps the result sensible even if a
/// stray older one exists.
TaskOccurrence? _latest(List<TaskOccurrence> stored) {
  TaskOccurrence? latest;
  for (final TaskOccurrence occurrence in stored) {
    if (latest == null || occurrence.date.isAfter(latest.date)) {
      latest = occurrence;
    }
  }
  return latest;
}

/// The first day on or after [today] on which the recurring [task] repeats,
/// with the status stored for it in [stored], or null when it doesn't
/// repeat within [_maxDaysAhead] days.
TaskOccurrence? _nextRecurringDay(
  Task task,
  List<TaskOccurrence> stored,
  DateTime today,
) {
  for (int offset = 0; offset < _maxDaysAhead; offset++) {
    final DateTime day = DateTime(today.year, today.month, today.day + offset);
    if (!recursOn(task, day)) {
      continue;
    }
    for (final TaskOccurrence occurrence in stored) {
      if (occurrence.date == day) {
        return occurrence;
      }
    }
    return TaskOccurrence(
      taskId: task.id,
      date: day,
      statusId: defaultTaskStatuses.first.id,
    );
  }
  return null;
}
