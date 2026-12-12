import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/domain/services/days_between.dart';

void main() {
  test('counts calendar days, also across daylight saving changes', () {
    expect(daysBetween(DateTime(2026, 3, 12), DateTime(2026, 3, 12, 23)), 0);
    expect(daysBetween(DateTime(2026, 3, 28), DateTime(2026, 3, 30)), 2);
    expect(daysBetween(DateTime(2026, 10, 24), DateTime(2026, 10, 26)), 2);
    expect(daysBetween(DateTime(2026, 3, 30), DateTime(2026, 3, 28)), -2);
  });
}
