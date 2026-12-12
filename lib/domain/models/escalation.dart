import 'priority.dart';

/// Record of the end-of-day rule moving an unfinished one-time task (UC-09):
/// from which day to which day, and its priority before it was raised.
class const Escalation({
  required this.fromDate,
  required this.toDate,
  required this.previousPriority,
}) {
  /// Day the task was scheduled on and not finished.
  final DateTime fromDate;

  /// Day the task was moved to.
  final DateTime toDate;

  final Priority previousPriority;
}
