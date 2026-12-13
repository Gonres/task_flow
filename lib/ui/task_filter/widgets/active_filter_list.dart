import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../core/format/format_priority.dart';
import '../view_model/task_filter_view_model.dart';

/// Row of removable chips for the active filters, so that it's always clear
/// why some tasks are hidden.
class ActiveFilterList extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final TaskFilterViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final String? assignee = viewModel.assigneeLabel;
    final String? project = viewModel.projectName(viewModel.filter.projectId);
    final String? type = viewModel.typeName(viewModel.filter.typeId);

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        if (assignee != null)
          InputChip(
            avatar: const Icon(Icons.person_outline_rounded, size: 18),
            label: Text(assignee),
            onDeleted: () => viewModel.setAssignee(null),
          ),
        if (project != null)
          InputChip(
            avatar: const Icon(Icons.folder_outlined, size: 18),
            label: Text(project),
            onDeleted: () => viewModel.setProject(null),
          ),
        if (type != null)
          InputChip(
            avatar: const Icon(Icons.sell_outlined, size: 18),
            label: Text(type),
            onDeleted: () => viewModel.setType(null),
          ),
        for (final Priority priority in Priority.values.reversed)
          if (viewModel.filter.priorities.contains(priority))
            InputChip(
              avatar: const Icon(Icons.flag_outlined, size: 18),
              label: Text(formatPriority(priority)),
              onDeleted: () => viewModel.togglePriority(priority),
            ),
      ],
    );
  }
}
