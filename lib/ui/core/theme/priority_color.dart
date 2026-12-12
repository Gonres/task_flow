import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';

/// Returns the design system color of [priority] for the [brightness] of the
/// theme. Dark themes get lighter shades so that the text stays readable.
/// Always shown together with the priority's name, never as color alone.
Color priorityColor(Priority priority, Brightness brightness) {
  final bool isDark = brightness == Brightness.dark;
  return switch (priority) {
    Priority.high => isDark ? const Color(0xFFF2878A) : const Color(0xFFC9353A),
    Priority.medium =>
      isDark ? const Color(0xFFE5AE55) : const Color(0xFFB26A00),
    Priority.low => isDark ? const Color(0xFF5CC994) : const Color(0xFF23855A),
  };
}
