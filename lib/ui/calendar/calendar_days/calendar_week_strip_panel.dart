import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../core/format/weekday_names.dart';
import '../view_model/calendar_view_model.dart';
import 'month_day_tile.dart';

/// The selected day's week above the day view: each day's initial, its
/// number, and dots in the priority colours of its tasks, so that busy and
/// urgent days stand out. Tapping a day shows it.
class CalendarWeekStripPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final CalendarViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      children: <Widget>[
        for (final DateTime date in viewModel.selectedWeek)
          Expanded(
            child: Column(
              children: <Widget>[
                Text(
                  weekdayNames[date.weekday - 1].substring(0, 1),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: date == viewModel.today
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                MonthDayTile(
                  date: date,
                  priorities: <Priority>[
                    for (final ScheduledTask scheduled in viewModel.tasksOn(
                      date,
                    ))
                      scheduled.task.priority,
                  ],
                  isSelected: date == viewModel.selectedDate,
                  isToday: date == viewModel.today,
                  isInMonth: true,
                  onTap: () => viewModel.selectDate(date),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
