import 'package:material_ui/material_ui.dart';

import '../../../domain/models/progress.dart';

/// The team's progress this week: a sentence such as "14 of 18 tasks done
/// this week" over a bar that fills as tasks get finished.
class TeamProgressPanel extends StatelessWidget {
  const new({super.key, required this.progress, required this.label});

  final Progress progress;

  /// The progress in words.
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.fraction,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}
