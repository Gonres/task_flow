import '../../../domain/models/escalation.dart';
import 'format_priority.dart';
import 'month_names.dart';

/// Returns the note shown on a task that the end-of-day rule moved, such as
/// "Moved from yesterday · was Medium" or "Moved from 9 Mar · was Low".
String formatEscalationNote(Escalation escalation) {
  final DateTime from = escalation.fromDate;
  final DateTime dayBefore = DateTime(
    escalation.toDate.year,
    escalation.toDate.month,
    escalation.toDate.day - 1,
  );
  final String day = from == dayBefore
      ? 'yesterday'
      : '${from.day} ${monthNames[from.month - 1].substring(0, 3)}';
  return 'Moved from $day · was ${formatPriority(escalation.previousPriority)}';
}
