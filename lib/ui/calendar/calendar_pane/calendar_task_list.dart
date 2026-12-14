import 'package:material_ui/material_ui.dart';

import '../../../domain/models/scheduled_task.dart';
import '../../core/format/format_long_date.dart';
import '../../core/theme/color_from_hex.dart';
import '../../core/widgets/task_tile.dart';
import '../../task_detail/task_detail_screen/open_task_detail_screen.dart';
import '../view_model/calendar_view_model.dart';

/// Tasks of [days] under a heading per day, for the day and week views and
/// below the month grid. Tapping a card opens its details; a long press
/// moves a one-time task to another day (UC-07).
class CalendarTaskList extends StatelessWidget {
  const new({
    super.key,
    required this.viewModel,
    required this.days,
    this.showHeadings = true,
  });

  final CalendarViewModel viewModel;
  final List<DateTime> days;

  /// Whether each day gets a heading with its date; off when the day is
  /// already named above the list.
  final bool showHeadings;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? mutedStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final DateTime day in days) ...<Widget>[
          if (showHeadings)
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(
                day == viewModel.today
                    ? 'Today · ${formatLongDate(day)}'
                    : formatLongDate(day),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: day == viewModel.today
                      ? theme.colorScheme.primary
                      : null,
                ),
              ),
            ),
          ..._buildTasks(context, day, mutedStyle),
        ],
      ],
    );
  }

  /// Returns the cards of [day], or a short note when it has none. Says
  /// nothing about an empty day until the tasks have loaded, because it may
  /// not be empty.
  List<Widget> _buildTasks(
    BuildContext context,
    DateTime day,
    TextStyle? mutedStyle,
  ) {
    final List<ScheduledTask> tasks = viewModel.tasksOn(day);
    if (tasks.isEmpty && !viewModel.hasLoadedTasks) {
      return const <Widget>[];
    }
    if (tasks.isEmpty) {
      return <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('No tasks', style: mutedStyle),
        ),
      ];
    }
    return <Widget>[
      for (final ScheduledTask scheduled in tasks)
        Padding(
          key: ValueKey<String>('${scheduled.task.id}-$day'),
          padding: const EdgeInsets.only(bottom: 12),
          child: TaskTile(
            task: scheduled.task,
            isDone: viewModel.isDone(scheduled.occurrence.statusId),
            projectName: viewModel.filterViewModel.projectName(
              scheduled.task.projectId,
            ),
            typeName: viewModel.filterViewModel.typeName(scheduled.task.typeId),
            accentColor: colorFromHex(
              viewModel.filterViewModel.typeColorHex(scheduled.task.typeId),
            ),
            onTap: () => openTaskDetailScreen(
              context,
              scheduled: scheduled,
              user: viewModel.user,
            ),
            onLongPress: () => _moveTask(context, scheduled),
          ),
        ),
    ];
  }

  /// Asks for a new day for [scheduled] and moves it there. Tells the user
  /// when the task can't be moved or saving failed.
  Future<void> _moveTask(BuildContext context, ScheduledTask scheduled) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? reason = viewModel.cannotMoveReason(scheduled);
    if (reason != null) {
      messenger.showSnackBar(SnackBar(content: Text(reason)));
      return;
    }
    final DateTime from = scheduled.occurrence.date;
    final DateTime? picked = await showDatePicker(
      context: context,
      helpText: 'Move "${scheduled.task.title}" to',
      initialDate: from,
      firstDate: DateTime(from.year - 1),
      lastDate: DateTime(from.year + 2),
    );
    if (picked == null) {
      return;
    }
    final String? error = await viewModel.moveTask(scheduled, picked);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Moved to ${formatLongDate(picked)}')),
    );
  }
}
