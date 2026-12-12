import 'package:material_ui/material_ui.dart';

import '../../../domain/models/recurrence_frequency.dart';
import '../../../domain/models/task.dart';
import '../../core/format/format_minutes.dart';
import '../../core/format/format_priority.dart';
import '../../core/theme/priority_color.dart';

/// Card of one task on the daily board: priority, title, estimate and, for
/// recurring tasks, how often it repeats. Finished tasks have their title
/// struck through.
class TaskTile extends StatelessWidget {
  const new({
    super.key,
    required this.task,
    required this.isDone,
    required this.onTap,
    required this.onLongPress,
  });

  final Task task;
  final bool isDone;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color muted = theme.colorScheme.onSurfaceVariant;
    final TextStyle? metaStyle = theme.textTheme.bodySmall?.copyWith(
      color: muted,
    );
    final RecurrenceFrequency? recurrence = task.recurrence;

    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      task.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        color: isDone ? muted : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    formatPriority(task.priority),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: priorityColor(task.priority, theme.brightness),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Icon(Icons.schedule_rounded, size: 16, color: muted),
                  const SizedBox(width: 4),
                  Text(formatMinutes(task.estimatedMinutes), style: metaStyle),
                  if (recurrence != null) ...<Widget>[
                    const SizedBox(width: 16),
                    Icon(
                      Icons.repeat_rounded,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _recurrenceLabel(recurrence),
                      style: metaStyle?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _recurrenceLabel(RecurrenceFrequency recurrence) {
  return switch (recurrence) {
    RecurrenceFrequency.daily => 'Daily',
    RecurrenceFrequency.weekly => 'Weekly',
    RecurrenceFrequency.monthly => 'Monthly',
  };
}
