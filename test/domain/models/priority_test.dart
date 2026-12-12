import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/models/priority.dart';

void main() {
  test('escalated raises the priority by one level and stops at high', () {
    expect(Priority.low.escalated, Priority.medium);
    expect(Priority.medium.escalated, Priority.high);
    expect(Priority.high.escalated, Priority.high);
  });

  test('escalatedBy raises several levels and stops at high', () {
    expect(Priority.low.escalatedBy(0), Priority.low);
    expect(Priority.low.escalatedBy(1), Priority.medium);
    expect(Priority.low.escalatedBy(5), Priority.high);
  });
}
