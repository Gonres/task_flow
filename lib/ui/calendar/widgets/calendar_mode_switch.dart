import 'package:material_ui/material_ui.dart';

import '../view_model/calendar_mode.dart';

/// Switches the calendar between showing a day, a week or a month.
class CalendarModeSwitch extends StatelessWidget {
  const new({super.key, required this.mode, required this.onChanged});

  final CalendarMode mode;
  final ValueChanged<CalendarMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<CalendarMode>(
        showSelectedIcon: false,
        segments: <ButtonSegment<CalendarMode>>[
          for (final CalendarMode option in CalendarMode.values)
            ButtonSegment<CalendarMode>(
              value: option,
              label: Text(option.label),
            ),
        ],
        selected: <CalendarMode>{mode},
        onSelectionChanged: (Set<CalendarMode> selection) {
          onChanged(selection.first);
        },
      ),
    );
  }
}
