import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../core/format/weekday_names.dart';
import '../view_model/calendar_view_model.dart';
import 'month_day_tile.dart';

/// Month view: weekday initials over full weeks from Monday to Sunday.
/// Tapping a day selects it and lists its tasks below the grid.
class MonthGridPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final CalendarViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<DateTime> days = viewModel.visibleDays;

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            for (final String weekday in weekdayNames)
              Expanded(
                child: Text(
                  weekday.substring(0, 1),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (int week = 0; week < days.length ~/ 7; week++)
          Row(
            children: <Widget>[
              for (final DateTime date in days.skip(week * 7).take(7))
                Expanded(child: _buildDay(date)),
            ],
          ),
      ],
    );
  }

  Widget _buildDay(DateTime date) {
    return MonthDayTile(
      date: date,
      priorities: <Priority>[
        for (final ScheduledTask scheduled in viewModel.tasksOn(date))
          scheduled.task.priority,
      ],
      isSelected: date == viewModel.selectedDate,
      isToday: date == viewModel.today,
      isInMonth: viewModel.isInSelectedMonth(date),
      onTap: () => viewModel.selectDate(date),
    );
  }
}
