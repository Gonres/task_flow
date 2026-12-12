import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/escalation.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/ui/core/format/format_escalation_note.dart';

void main() {
  test('names yesterday and older days', () {
    expect(
      formatEscalationNote(
        Escalation(
          fromDate: DateTime(2026, 3, 4),
          toDate: DateTime(2026, 3, 5),
          previousPriority: Priority.medium,
        ),
      ),
      'Moved from yesterday · was Medium',
    );
    expect(
      formatEscalationNote(
        Escalation(
          fromDate: DateTime(2026, 3, 9),
          toDate: DateTime(2026, 3, 12),
          previousPriority: Priority.low,
        ),
      ),
      'Moved from 9 Mar · was Low',
    );
  });
}
