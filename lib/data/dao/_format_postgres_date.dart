/// Formats [date] as `YYYY-MM-DD`, the format of Postgres `date` columns,
/// dropping the time of day.
String formatPostgresDate(DateTime date) {
  final String month = date.month.toString().padLeft(2, '0');
  final String day = date.day.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-$month-$day';
}
