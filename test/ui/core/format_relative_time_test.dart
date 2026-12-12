import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/ui/core/format/format_relative_time.dart';

void main() {
  final DateTime now = DateTime(2026, 3, 12, 14, 22);

  test('describes recent times in minutes and hours', () {
    expect(formatRelativeTime(now, now), 'just now');
    expect(formatRelativeTime(DateTime(2026, 3, 12, 14, 17), now), '5m ago');
    expect(formatRelativeTime(DateTime(2026, 3, 12, 9), now), '5h ago');
  });

  test('describes older times by day', () {
    expect(formatRelativeTime(DateTime(2026, 3, 11, 23, 50), now), 'Yesterday');
    expect(formatRelativeTime(DateTime(2026, 3, 2, 9), now), '2 Mar');
  });
}
