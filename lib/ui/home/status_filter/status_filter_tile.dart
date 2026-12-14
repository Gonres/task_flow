import 'package:material_ui/material_ui.dart';

/// Pill with a status [label] and its task [count]. The selected one is
/// drawn dark on light, the others light grey.
class StatusFilterTile extends StatelessWidget {
  const new({
    super.key,
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color foreground = isSelected
        ? theme.colorScheme.onInverseSurface
        : theme.colorScheme.onSurface;

    return Material(
      color: isSelected
          ? theme.colorScheme.inverseSurface
          : theme.colorScheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(color: foreground),
              ),
              const SizedBox(width: 10),
              _buildCount(theme, foreground),
            ],
          ),
        ),
      ),
    );
  }

  /// Returns the [count] on a translucent rounded badge in [foreground].
  Widget _buildCount(ThemeData theme, Color foreground) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          '$count',
          style: theme.textTheme.labelLarge?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
