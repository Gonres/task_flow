/// Returns midnight of [date], so that days compare equal regardless of
/// their time.
DateTime dateOnly(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}
