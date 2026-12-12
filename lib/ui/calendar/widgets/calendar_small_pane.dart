import 'package:material_ui/material_ui.dart';

import '../../core/widgets/tasks_load_error_placeholder.dart';
import '../../task_filter/widgets/task_filter_bar_panel.dart';
import '../view_model/calendar_mode.dart';
import '../view_model/calendar_view_model.dart';
import 'calendar_header_panel.dart';
import 'calendar_task_list.dart';
import 'month_grid_panel.dart';

/// Calendar tab for phones (M-03): the header with the mode switch, then the
/// selected day's tasks, the week's tasks day by day, or the month grid with
/// the selected day's tasks below it.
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
        const SizedBox(height: 8),
        if (loadError != null)
          TasksLoadErrorPlaceholder(message: loadError)
        else if (viewModel.isLoading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ..._buildMode(),
      ],
    );
  }

  /// Returns the content of the selected mode.
  List<Widget> _buildMode() {
    switch (viewModel.mode) {
      case CalendarMode.day:
        return <Widget>[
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
