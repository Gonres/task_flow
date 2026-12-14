import 'package:material_ui/material_ui.dart';

import '../../../domain/models/scheduled_task.dart';
import '../../core/theme/color_from_hex.dart';
import '../../core/widgets/task_tile.dart';
import '../../task_detail/task_detail_screen/open_task_detail_screen.dart';
import '../view_model/backlog_view_model.dart';

/// The backlog's tasks in three sections: one-time tasks still to do,
/// recurring tasks, and finished tasks, which stay folded away behind a
/// button until asked for. Tapping a card opens its details.
class BacklogTaskList extends StatelessWidget {
  const new({super.key, required this.viewModel});

  static const Key completedButtonKey = Key('backlogCompletedButton');

  final BacklogViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final List<ScheduledTask> scheduled = viewModel.scheduledTasks;
    final List<ScheduledTask> recurring = viewModel.recurringTasks;
    final List<ScheduledTask> completed = viewModel.completedTasks;

    return ListView(
      // Leaves room below the last card for the floating + button.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: <Widget>[
        ..._buildSection(context, 'Scheduled', scheduled),
        ..._buildSection(context, 'Recurring', recurring),
        if (completed.isNotEmpty) ...<Widget>[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: completedButtonKey,
              onPressed: viewModel.toggleCompleted,
              icon: Icon(
                viewModel.showsCompleted
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              label: Text(
                viewModel.showsCompleted
                    ? 'Hide completed'
                    : 'Show ${completed.length} completed',
              ),
            ),
          ),
          if (viewModel.showsCompleted)
            for (final ScheduledTask task in completed)
              _buildTile(context, task),
        ],
      ],
    );
  }

  /// Returns a heading with [label] and the number of [tasks], followed by
  /// their cards, or nothing when [tasks] is empty.
  List<Widget> _buildSection(
    BuildContext context,
    String label,
    List<ScheduledTask> tasks,
  ) {
    if (tasks.isEmpty) {
      return const <Widget>[];
    }
    final ThemeData theme = Theme.of(context);
    return <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(
          '$label · ${tasks.length}',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      for (final ScheduledTask task in tasks) _buildTile(context, task),
    ];
  }

  /// Returns the card of [scheduled] with its day and status.
  Widget _buildTile(BuildContext context, ScheduledTask scheduled) {
    return Padding(
      key: ValueKey<String>(scheduled.task.id),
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
        scheduleNote: viewModel.scheduleNote(scheduled),
        onTap: () => openTaskDetailScreen(
          context,
          scheduled: scheduled,
          user: viewModel.user,
        ),
      ),
    );
  }
}
