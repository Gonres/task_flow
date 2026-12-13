import '../models/progress.dart';
import '../models/scheduled_task.dart';

/// Counts the [scheduled] tasks and how many of them are in a status from
/// [doneStatusIds]. Every day of a recurring task counts on its own, like it
/// does on the board.
Progress progressOf(
  Iterable<ScheduledTask> scheduled,
  Set<String> doneStatusIds,
) {
  int done = 0;
  int total = 0;
  for (final ScheduledTask item in scheduled) {
    total++;
    if (doneStatusIds.contains(item.occurrence.statusId)) {
      done++;
    }
  }
  return Progress(done: done, total: total);
}
