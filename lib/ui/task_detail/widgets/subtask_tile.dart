import 'package:material_ui/material_ui.dart';

import '../../../domain/models/subtask.dart';

/// One step of a task with a checkbox. Checked steps are struck through.
/// The checkbox is disabled when [onToggle] is null.
class SubtaskTile extends StatelessWidget {
  const new({super.key, required this.subtask, required this.onToggle});

  final Subtask subtask;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return CheckboxListTile(
      value: subtask.isDone,
      onChanged: onToggle == null ? null : (_) => onToggle!(),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        subtask.title,
        style: theme.textTheme.bodyLarge?.copyWith(
          decoration: subtask.isDone ? TextDecoration.lineThrough : null,
          color: subtask.isDone ? theme.colorScheme.onSurfaceVariant : null,
        ),
      ),
    );
  }
}
