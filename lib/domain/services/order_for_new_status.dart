import '../models/task_status.dart';

/// Returns the workflow position of a new custom status: just before the
/// first finished status, so that "In Review" lands between "In Progress"
/// and "Completed". Falls back to the end when there is no gap left there or
/// no finished status at all. [statuses] must be in workflow order.
int orderForNewStatus(List<TaskStatus> statuses) {
  if (statuses.isEmpty) {
    return 10;
  }
  final int doneIndex = statuses.indexWhere((TaskStatus s) => s.isDone);
  final int lastOrder = statuses.last.order;
  if (doneIndex <= 0) {
    return lastOrder + 10;
  }
  final int before = statuses[doneIndex - 1].order;
  final int after = statuses[doneIndex].order;
  final int middle = (before + after) ~/ 2;
  return middle == before ? lastOrder + 10 : middle;
}
