import '../models/scheduled_task.dart';
import '../models/workload.dart';

/// Adds up the unfinished [scheduled] tasks per assignee id. A task with
/// several assignees counts fully for each of them, because each is
/// responsible for it. Tasks in a status from [doneStatusIds] are left out.
Map<String, Workload> workloadByMember(
  Iterable<ScheduledTask> scheduled,
  Set<String> doneStatusIds,
) {
  final Map<String, Workload> workloads = <String, Workload>{};
  for (final ScheduledTask item in scheduled) {
    if (doneStatusIds.contains(item.occurrence.statusId)) {
      continue;
    }
    for (final String memberId in item.task.assigneeIds) {
      final Workload current = workloads[memberId] ?? const Workload();
      workloads[memberId] = Workload(
        taskCount: current.taskCount + 1,
        minutes: current.minutes + item.task.estimatedMinutes,
      );
    }
  }
  return workloads;
}
