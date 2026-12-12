/// How much time the calendar shows at once (REQ-F05).
enum CalendarMode {
  day('Day'),
  week('Week'),
  month('Month');

  const CalendarMode(this.label);

  /// Name of the mode as shown on the mode switch.
  final String label;
}
