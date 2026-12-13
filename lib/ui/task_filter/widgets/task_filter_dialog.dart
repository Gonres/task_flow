import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/task_type.dart';
import '../../../domain/models/user.dart';
import '../../core/format/format_priority.dart';
import '../view_model/task_filter_view_model.dart';

/// Sheet for choosing whose tasks, which project, which type and which
/// priorities to show. Applies every choice right away, so the tasks behind
/// it update while choosing.
class TaskFilterDialog extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final TaskFilterViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: viewModel, builder: _buildContent);
  }

  /// Returns the assignee, project, type and priority choices with Clear
  /// all and Done.
  Widget _buildContent(BuildContext context, Widget? child) {
    final ThemeData theme = Theme.of(context);
    final String? assigneeId = viewModel.filter.assigneeId;
    final List<User> others = viewModel.members.where((User member) {
      return member.id != viewModel.user.id;
    }).toList();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Filters', style: theme.textTheme.titleMedium),
                ),
                TextButton(
                  onPressed: viewModel.filterCount > 0 ? viewModel.clear : null,
                  child: const Text('Clear all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Assigned to', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                ChoiceChip(
                  label: const Text('Anyone'),
                  selected: assigneeId == null,
                  onSelected: (_) => viewModel.setAssignee(null),
                ),
                ChoiceChip(
                  label: const Text('Me'),
                  selected: assigneeId == viewModel.user.id,
                  onSelected: (_) => viewModel.setAssignee(viewModel.user.id),
                ),
                for (final User member in others)
                  ChoiceChip(
                    label: Text(member.name),
                    selected: assigneeId == member.id,
                    onSelected: (_) => viewModel.setAssignee(member.id),
                  ),
              ],
            ),
            if (viewModel.projectOptions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Text('Project', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: const Text('Any'),
                    selected: viewModel.filter.projectId == null,
                    onSelected: (_) => viewModel.setProject(null),
                  ),
                  for (final Project project in viewModel.projectOptions)
                    ChoiceChip(
                      label: Text(project.name),
                      selected: viewModel.filter.projectId == project.id,
                      onSelected: (_) => viewModel.setProject(project.id),
                    ),
                ],
              ),
            ],
            if (viewModel.typeOptions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 20),
              Text('Type', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: const Text('Any'),
                    selected: viewModel.filter.typeId == null,
                    onSelected: (_) => viewModel.setType(null),
                  ),
                  for (final TaskType type in viewModel.typeOptions)
                    ChoiceChip(
                      label: Text(type.name),
                      selected: viewModel.filter.typeId == type.id,
                      onSelected: (_) => viewModel.setType(type.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text('Priority', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (final Priority priority in Priority.values.reversed)
                  FilterChip(
                    label: Text(formatPriority(priority)),
                    selected: viewModel.filter.priorities.contains(priority),
                    onSelected: (_) => viewModel.togglePriority(priority),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
