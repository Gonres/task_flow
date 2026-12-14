import 'package:material_ui/material_ui.dart';

import '../../../domain/models/subtask.dart';
import '../task_detail_screen/add_item_standalone_field.dart';
import 'subtask_tile.dart';

/// The task's steps with their progress, such as "2 of 4", and an input for
/// adding another step. Read-only when [canEdit] is false.
class SubtaskList extends StatelessWidget {
  const new({
    super.key,
    required this.subtasks,
    required this.doneCount,
    required this.canEdit,
    required this.onToggle,
    required this.onAdd,
  });

  final List<Subtask> subtasks;
  final int doneCount;
  final bool canEdit;
  final ValueChanged<Subtask> onToggle;
  final Future<bool> Function(String title) onAdd;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text('Subtasks', style: theme.textTheme.titleMedium),
            ),
            if (subtasks.isNotEmpty)
              Text(
                '$doneCount of ${subtasks.length}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (final Subtask subtask in subtasks)
          SubtaskTile(
            key: ValueKey<String>(subtask.id),
            subtask: subtask,
            onToggle: canEdit ? () => onToggle(subtask) : null,
          ),
        if (canEdit) ...<Widget>[
          const SizedBox(height: 8),
          AddItemStandaloneField(
            hintText: 'Add subtask',
            icon: Icons.add_rounded,
            onSubmitted: onAdd,
          ),
        ],
        if (!canEdit && subtasks.isEmpty)
          Text(
            'No subtasks.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
