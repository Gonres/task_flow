import 'package:material_ui/material_ui.dart';

import '../../task_filter/filter_bar/search_button.dart';
import '../../task_filter/filter_dialog/filter_button.dart';
import '../../task_filter/filter_dialog/show_task_filter_dialog.dart';
import '../../task_filter/view_model/task_filter_view_model.dart';
import '../view_model/calendar_view_model.dart';
import 'calendar_mode_switch.dart';

/// Top of the calendar, laid out like the other tabs' headers: what it
/// shows, which opens a date picker to jump to any day, week or month, a
/// button back to today while today is out of view, search and filters;
/// below them the day / week / month switch with arrows to page through.
class CalendarHeaderPanel extends StatelessWidget {
  const new({super.key, required this.viewModel});

  static const Key titleButtonKey = Key('calendarTitleButton');
  static const Key todayButtonKey = Key('calendarTodayButton');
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
            Expanded(child: _buildTitle(context, theme, unit)),
            if (!viewModel.isShowingToday)
              TextButton(
                key: todayButtonKey,
                onPressed: viewModel.showToday,
                child: const Text('Today'),
              ),
            SearchButton(onPressed: filter.openSearch),
            const SizedBox(width: 8),
            FilterButton(
              count: filter.filterCount,
              onPressed: () => showTaskFilterDialog(context, filter),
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
            const SizedBox(width: 4),
            IconButton(
              key: previousButtonKey,
              tooltip: 'Previous $unit',
              onPressed: viewModel.showPrevious,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            IconButton(
              key: nextButtonKey,
              tooltip: 'Next $unit',
              onPressed: viewModel.showNext,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ],
    );
  }

  /// Returns the title with an arrow, as a button that opens the date
  /// picker. A long title, such as a week across two months, shrinks
  /// rather than being cut off.
  Widget _buildTitle(BuildContext context, ThemeData theme, String unit) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: InkWell(
        key: titleButtonKey,
        onTap: () => _pickDate(context, unit),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    viewModel.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
              const Icon(Icons.arrow_drop_down_rounded),
            ],
          ),
        ),
      ),
    );
  }

  /// Asks for a date and shows its day, week or month, depending on the
  /// mode named by [unit]. Offers two years back and three ahead, and starts
  /// on today when the shown day lies outside that range.
  Future<void> _pickDate(BuildContext context, String unit) async {
    final DateTime today = viewModel.today;
    final DateTime first = DateTime(today.year - 2);
    final DateTime last = DateTime(today.year + 3, 12, 31);
    final DateTime selected = viewModel.selectedDate;
    final bool isInRange = !selected.isBefore(first) && !selected.isAfter(last);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isInRange ? selected : today,
      currentDate: today,
      firstDate: first,
      lastDate: last,
      helpText: 'Go to $unit',
    );
    if (picked != null) {
      viewModel.selectDate(picked);
    }
  }
}
