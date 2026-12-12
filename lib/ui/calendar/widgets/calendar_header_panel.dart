import 'package:material_ui/material_ui.dart';

import '../../task_filter/view_model/task_filter_view_model.dart';
import '../../task_filter/widgets/filter_button.dart';
import '../../task_filter/widgets/search_button.dart';
import '../../task_filter/widgets/show_task_filter_dialog.dart';
import '../view_model/calendar_view_model.dart';
import 'calendar_mode_switch.dart';

/// Top of the calendar: what it shows, arrows to page through days, weeks or
/// months, a button back to today, the day / week / month switch, search
/// and filters.
class CalendarHeaderPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  static const Key previousButtonKey = Key('calendarPreviousButton');
  static const Key nextButtonKey = Key('calendarNextButton');

  final CalendarViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String unit = viewModel.mode.label.toLowerCase();
    final TaskFilterViewModel filter = viewModel.filterViewModel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                viewModel.title,
                style: theme.textTheme.headlineSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              key: previousButtonKey,
              tooltip: 'Previous $unit',
              onPressed: viewModel.showPrevious,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            TextButton(
              onPressed: viewModel.showToday,
              child: const Text('Today'),
            ),
            IconButton(
              key: nextButtonKey,
              tooltip: 'Next $unit',
              onPressed: viewModel.showNext,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: CalendarModeSwitch(
                mode: viewModel.mode,
                onChanged: viewModel.selectMode,
              ),
            ),
            const SizedBox(width: 8),
            SearchButton(onPressed: filter.openSearch),
            const SizedBox(width: 8),
            FilterButton(
              count: filter.filterCount,
              onPressed: () => showTaskFilterDialog(context, filter),
            ),
          ],
        ),
      ],
    );
  }
}
