import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../core/format/format_priority.dart';

/// Low, medium and high buttons for a task's priority. Applies the choice
/// right away through [onChanged].
class PriorityStandaloneField extends StatelessWidget {
  const new({super.key, required this.priority, required this.onChanged});

  final Priority priority;
  final ValueChanged<Priority> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Priority', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<Priority>(
            showSelectedIcon: false,
            segments: <ButtonSegment<Priority>>[
              for (final Priority option in Priority.values)
                ButtonSegment<Priority>(
                  value: option,
                  label: Text(formatPriority(option)),
                ),
            ],
            selected: <Priority>{priority},
            onSelectionChanged: (Set<Priority> selection) {
              onChanged(selection.first);
            },
          ),
        ),
      ],
    );
  }
}
