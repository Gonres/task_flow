import 'package:material_ui/material_ui.dart';

/// Fills the body of a navigation [section] that isn't built yet.
class ComingSoonPlaceholder extends StatelessWidget {
  const new({super.key, required this.section});

  final String section;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Center(
      child: Text(
        '$section is coming soon',
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
