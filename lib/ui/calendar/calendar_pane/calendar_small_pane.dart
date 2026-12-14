import 'package:material_ui/material_ui.dart';

import '../../core/widgets/load_error_panel.dart';
import '../../task_filter/filter_bar/task_filter_bar_panel.dart';
import '../calendar_days/calendar_week_strip_panel.dart';
import '../calendar_days/month_grid_panel.dart';
import '../view_model/calendar_mode.dart';
import '../view_model/calendar_view_model.dart';
import 'calendar_header_panel.dart';
import 'calendar_task_list.dart';

/// Calendar tab for phones (M-03): the header with the mode switch, then the
/// selected day's tasks under a strip of its week, the week's tasks day by day, or the month grid with
/// the selected day's tasks below it. The days show even while the tasks
/// load or can't be loaded, with a thin bar or a banner saying so, because
/// the calendar itself doesn't depend on them.
class CalendarSmallPane extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final CalendarViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final String? loadError = viewModel.loadError;

    return ListView(
      // Leaves room below the last card for the floating + button.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: <Widget>[
        CalendarHeaderPanel(viewModel: viewModel),
        const SizedBox(height: 12),
        TaskFilterBarPanel(viewModel: viewModel.filterViewModel),
        // Reserves the bar's height, so that the calendar doesn't jump when
        // loading starts or ends.
        SizedBox(
          height: 8,
          child: viewModel.isLoading
              ? const Align(
                  alignment: Alignment.topCenter,
                  child: LinearProgressIndicator(minHeight: 2),
                )
              : null,
        ),
        if (loadError != null) ...<Widget>[
          LoadErrorPanel(message: loadError),
          const SizedBox(height: 8),
        ],
        ..._buildMode(),
      ],
    );
  }

  /// Returns the content of the selected mode.
  List<Widget> _buildMode() {
    switch (viewModel.mode) {
      case CalendarMode.day:
        return <Widget>[
          CalendarWeekStripPanel(viewModel: viewModel),
          const Divider(height: 24),
          CalendarTaskList(
            viewModel: viewModel,
            days: viewModel.visibleDays,
            showHeadings: false,
          ),
        ];
      case CalendarMode.week:
        return <Widget>[
          CalendarTaskList(viewModel: viewModel, days: viewModel.visibleDays),
        ];
      case CalendarMode.month:
        return <Widget>[
          const SizedBox(height: 8),
          MonthGridPanel(viewModel: viewModel),
          const Divider(height: 24),
          CalendarTaskList(
            viewModel: viewModel,
            days: <DateTime>[viewModel.selectedDate],
          ),
        ];
    }
  }
}
