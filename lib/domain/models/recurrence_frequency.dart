/// How often a recurring task repeats. Every repetition becomes its own
/// occurrence, so a missed day stays incomplete without blocking the next.
enum RecurrenceFrequency {
  /// Every day from the start date.
  daily,

  /// On the start date's weekday every week.
  weekly,

  /// On the start date's day of the month every month.
  monthly,
}
