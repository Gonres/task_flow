import '../../../domain/models/priority.dart';

/// Returns the name of [priority] as shown to the user, such as "Medium".
String formatPriority(Priority priority) {
  return switch (priority) {
    Priority.low => 'Low',
    Priority.medium => 'Medium',
    Priority.high => 'High',
  };
}
