import 'package:material_ui/material_ui.dart';

import '../../../domain/models/priority.dart';
import '../../core/theme/priority_color.dart';

/// Banner above the board saying that [count] unfinished tasks were moved to
/// this day and raised one priority level by the end-of-day rule (UC-09).
class EscalationBannerPanel extends StatelessWidget {
  const new({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color tint = priorityColor(Priority.medium, theme.brightness);
    final String tasks = count == 1
        ? '1 unfinished task was'
        : '$count unfinished tasks were';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            Icon(Icons.arrow_upward_rounded, size: 20, color: tint),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$tasks moved here and raised one priority level.',
                style: theme.textTheme.bodyMedium?.copyWith(color: tint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
