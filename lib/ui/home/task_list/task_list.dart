import 'package:material_ui/material_ui.dart';

import '../../../domain/models/escalation.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import '../../core/format/format_escalation_note.dart';
import '../../core/theme/color_from_hex.dart';
import '../../core/widgets/show_status_picker_dialog.dart';
import '../../core/widgets/task_tile.dart';
import '../../core/widgets/tasks_load_error_placeholder.dart';
import '../../task_detail/task_detail_screen/open_task_detail_screen.dart';
import '../../task_filter/filter_bar/no_matching_tasks_placeholder.dart';
import '../view_model/home_view_model.dart';
import 'empty_tasks_placeholder.dart';
import 'escalation_banner_panel.dart';

/// Cards of the selected day in the selected status column, or a loading,
/// error or empty state, with a banner on top when the end-of-day rule moved
/// tasks to this day. Tapping a card opens its details; a long press moves
/// it to another status straight from the board.
class TaskList extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final String? loadError = viewModel.loadError;
    if (loadError != null) {
      return TasksLoadErrorPlaceholder(message: loadError);
    }
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final List<ScheduledTask> tasks = viewModel.visibleTasks;
    if (tasks.isEmpty) {
      if (viewModel.filterViewModel.filter.isActive) {
        return NoMatchingTasksPlaceholder(
          onClear: viewModel.filterViewModel.clear,
        );
      }
      return const EmptyTasksPlaceholder();
    }
    final int movedCount = viewModel.movedTaskCount;
    final int offset = movedCount > 0 ? 1 : 0;
    return ListView.separated(
      // Leaves room below the last card for the floating + button.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: tasks.length + offset,
      separatorBuilder: (BuildContext context, int index) {
        return const SizedBox(height: 12);
      },
      itemBuilder: (BuildContext context, int index) {
        if (index < offset) {
          return EscalationBannerPanel(count: movedCount);
        }
        final ScheduledTask scheduled = tasks[index - offset];
        final Escalation? escalation = scheduled.task.escalation;
        return TaskTile(
          key: ValueKey<String>(scheduled.task.id),
          task: scheduled.task,
          isDone: viewModel.isDone(scheduled.occurrence.statusId),
          projectName: viewModel.filterViewModel.projectName(
            scheduled.task.projectId,
          ),
          typeName: viewModel.filterViewModel.typeName(scheduled.task.typeId),
          accentColor: colorFromHex(
            viewModel.filterViewModel.typeColorHex(scheduled.task.typeId),
          ),
          escalationNote: escalation?.toDate == scheduled.occurrence.date
              ? formatEscalationNote(escalation!)
              : null,
          onTap: () => openTaskDetailScreen(
            context,
            scheduled: scheduled,
            user: viewModel.user,
          ),
          onLongPress: () => _moveTask(context, scheduled),
        );
      },
    );
  }

  /// Asks for the new status of [scheduled], moves it there and tells the
  /// user when that failed.
  Future<void> _moveTask(BuildContext context, ScheduledTask scheduled) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final TaskStatus? status = await showStatusPickerDialog(
      context,
      scheduled: scheduled,
      statuses: viewModel.statuses,
    );
    if (status == null) {
      return;
    }
    final String? error = await viewModel.changeStatus(scheduled, status);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text('Moved to ${status.name}')),
      );
    }
  }
}
