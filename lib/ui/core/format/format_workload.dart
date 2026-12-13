import '../../../domain/models/workload.dart';
import 'format_minutes.dart';

/// Returns [workload] in words, such as "3 open tasks · 4h 30m this week",
/// or "No open tasks this week".
String formatWorkload(Workload workload) {
  if (workload.taskCount == 0) {
    return 'No open tasks this week';
  }
  final String tasks = workload.taskCount == 1
      ? '1 open task'
      : '${workload.taskCount} open tasks';
  return '$tasks · ${formatMinutes(workload.minutes)} this week';
}
