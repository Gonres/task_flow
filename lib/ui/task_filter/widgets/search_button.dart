import 'package:material_ui/material_ui.dart';

/// Round grey button that opens task search through [onPressed].
class SearchButton extends StatelessWidget {
  const new({super.key, required this.onPressed});

  static const Key buttonKey = Key('searchButton');

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return IconButton(
      key: buttonKey,
      onPressed: onPressed,
      tooltip: 'Search',
      iconSize: 28,
      style: IconButton.styleFrom(
        backgroundColor: theme.colorScheme.surfaceContainerHigh,
        fixedSize: const Size.square(56),
      ),
      icon: const Icon(Icons.search_rounded),
    );
  }
}
