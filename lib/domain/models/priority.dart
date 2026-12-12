/// How urgent a task is. The order matters: the end-of-day rule raises an
/// unfinished one-time task by one level.
enum Priority {
  low,
  medium,
  high;

  /// The next level up, or [high] when already at the top, because the
  /// end-of-day rule keeps high tasks at high while moving them forward.
  Priority get escalated {
    return switch (this) {
      Priority.low => Priority.medium,
      Priority.medium => Priority.high,
      Priority.high => Priority.high,
    };
  }

  /// This priority raised by [levels] levels, stopping at [high], for a task
  /// that missed [levels] days in a row.
  Priority escalatedBy(int levels) {
    final int index = (this.index + levels).clamp(
      0,
      Priority.values.length - 1,
    );
    return Priority.values[index];
  }
}
