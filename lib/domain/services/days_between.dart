/// Returns the number of calendar days from [from] to [to], negative when
/// [to] is earlier. Counts in UTC, because local days around a daylight
/// saving change last 23 or 25 hours and would round to the wrong number.
int daysBetween(DateTime from, DateTime to) {
  final DateTime start = DateTime.utc(from.year, from.month, from.day);
  final DateTime end = DateTime.utc(to.year, to.month, to.day);
  return end.difference(start).inDays;
}
