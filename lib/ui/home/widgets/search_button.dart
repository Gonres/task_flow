import 'package:material_ui/material_ui.dart';

/// Round grey button that will open task search.
class SearchButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return IconButton(
      // TODO: open task search.
      onPressed: () {},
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
