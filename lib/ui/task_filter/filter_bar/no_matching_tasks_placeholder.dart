import 'package:material_ui/material_ui.dart';

/// Message shown when tasks exist but none match the search and filters,
/// with a button to clear them (UC-08).
class NoMatchingTasksPlaceholder extends StatelessWidget {
  const new({super.key, required this.onClear});

  static const Key clearButtonKey = Key('clearFiltersButton');

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    // Scrolls instead of overflowing when the keyboard leaves little room.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.filter_alt_off_outlined,
              size: 56,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text('No matching tasks', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            OutlinedButton(
              key: clearButtonKey,
              onPressed: onClear,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
              child: const Text('Clear filters'),
            ),
          ],
        ),
      ),
    );
  }
}
