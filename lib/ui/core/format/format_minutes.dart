/// Returns a duration of [minutes] the way the design shows estimates, such
/// as "45m", "2h" or "1h 30m".
String formatMinutes(int minutes) {
  final int hours = minutes ~/ 60;
  final int rest = minutes % 60;
  if (hours == 0) {
    return '${rest}m';
  }
  if (rest == 0) {
    return '${hours}h';
  }
  return '${hours}h ${rest}m';
}
