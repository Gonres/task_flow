import 'package:material_ui/material_ui.dart';

/// Round grey button that opens the filters, with a badge showing how many
/// are active.
class FilterButton extends StatelessWidget {
  const new({super.key, required this.count, required this.onPressed});

  static const Key buttonKey = Key('filterButton');

  /// Number of active filters; no badge when zero.
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return IconButton(
      key: buttonKey,
      onPressed: onPressed,
      tooltip: 'Filter tasks',
      iconSize: 24,
      style: IconButton.styleFrom(
        backgroundColor: count > 0
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surfaceContainerHigh,
        fixedSize: const Size.square(44),
      ),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.tune_rounded),
      ),
    );
  }
}
