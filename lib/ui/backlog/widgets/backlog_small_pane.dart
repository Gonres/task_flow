import 'package:material_ui/material_ui.dart';

import '../../core/widgets/tasks_load_error_placeholder.dart';
import '../../home/task_list/empty_tasks_placeholder.dart';
import '../../task_filter/filter_bar/no_matching_tasks_placeholder.dart';
import '../../task_filter/filter_bar/task_filter_bar_panel.dart';
import '../view_model/backlog_view_model.dart';
import 'backlog_header_panel.dart';
import 'backlog_task_list.dart';

/// Backlog tab for phones: the header with search and filters, then every
/// task of the team in sections, or a loading, error or empty state.
class BacklogSmallPane extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final BacklogViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: BacklogHeaderPanel(filterViewModel: viewModel.filterViewModel),
        ),
        TaskFilterBarPanel(
          viewModel: viewModel.filterViewModel,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  /// Returns the task sections, or the state that replaces them.
  Widget _buildBody() {
    final String? loadError = viewModel.loadError;
    if (loadError != null) {
      return TasksLoadErrorPlaceholder(message: loadError);
    }
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!viewModel.hasTasks) {
      return const EmptyTasksPlaceholder();
    }
    if (!viewModel.hasMatchingTasks) {
      return NoMatchingTasksPlaceholder(
        onClear: viewModel.filterViewModel.clear,
      );
    }
    return BacklogTaskList(viewModel: viewModel);
  }
}
