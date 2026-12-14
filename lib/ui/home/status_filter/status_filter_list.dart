import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task_status.dart';
import '../view_model/home_view_model.dart';
import 'add_status_button.dart';
import 'show_add_status_dialog.dart';
import 'status_filter_tile.dart';

/// Horizontally scrolling row of task statuses with their task counts.
/// Tapping one shows only tasks with that status. Ends with a button for
/// adding a custom status.
class StatusFilterList extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: viewModel.statuses.length + 1,
        separatorBuilder: (BuildContext context, int index) {
          return const SizedBox(width: 12);
        },
        itemBuilder: (BuildContext context, int index) {
          if (index == viewModel.statuses.length) {
            return AddStatusButton(
              onPressed: () => showAddStatusDialog(context, viewModel),
            );
          }
          final TaskStatus status = viewModel.statuses[index];
          return StatusFilterTile(
            label: status.name,
            count: viewModel.taskCount(status),
            isSelected: status.id == viewModel.selectedStatusId,
            onTap: () => viewModel.selectStatus(status),
          );
        },
      ),
    );
  }
}
