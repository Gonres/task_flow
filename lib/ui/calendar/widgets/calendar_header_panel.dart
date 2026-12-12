import 'package:material_ui/material_ui.dart';

import '../view_model/calendar_view_model.dart';
import 'calendar_mode_switch.dart';

/// Top of the calendar: what it shows, arrows to page through days, weeks or
/// months, a button back to today, and the day / week / month switch.
class CalendarHeaderPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  static const Key previousButtonKey = Key('calendarPreviousButton');
  static const Key nextButtonKey = Key('calendarNextButton');

  final CalendarViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String unit = viewModel.mode.label.toLowerCase();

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
        CalendarModeSwitch(
          mode: viewModel.mode,
          onChanged: viewModel.selectMode,
        ),
      ],
    );
  }
}
