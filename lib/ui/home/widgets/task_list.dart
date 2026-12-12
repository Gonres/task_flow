import 'package:material_ui/material_ui.dart';

import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import '../../core/widgets/show_status_picker_dialog.dart';
import '../../task_detail/widgets/open_task_detail_screen.dart';
import '../view_model/home_view_model.dart';
import 'empty_tasks_placeholder.dart';
import 'task_tile.dart';
import 'tasks_load_error_placeholder.dart';

/// Cards of the selected day in the selected status column, or a loading,
/// error or empty state. Tapping a card opens its details; a long press
/// moves it to another status straight from the board.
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
      return const EmptyTasksPlaceholder();
    }
    return ListView.separated(
      // Leaves room below the last card for the floating + button.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: tasks.length,
      separatorBuilder: (BuildContext context, int index) {
        return const SizedBox(height: 12);
      },
      itemBuilder: (BuildContext context, int index) {
        final ScheduledTask scheduled = tasks[index];
        return TaskTile(
          key: ValueKey<String>(scheduled.task.id),
          task: scheduled.task,
          isDone: viewModel.isDone(scheduled.occurrence.statusId),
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
