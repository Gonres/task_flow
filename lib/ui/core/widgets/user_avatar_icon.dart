import 'package:material_ui/material_ui.dart';

/// Circle with the initials of the user's [name], [radius] pixels wide on
/// each side of the center.
class UserAvatarIcon extends StatelessWidget {
  const new({super.key, required this.name, this.radius = 28});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return CircleAvatar(
      radius: radius,
      backgroundColor: theme.colorScheme.tertiary,
      foregroundColor: theme.colorScheme.onTertiary,
      child: Text(
        _initialsOf(name),
        style: theme.textTheme.titleLarge?.copyWith(
          fontSize: radius * 0.75,
          color: theme.colorScheme.onTertiary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Returns the uppercase first letters of the first two words of [name], or
/// "?" when the name is blank.
String _initialsOf(String name) {
  final List<String> words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) {
    return '?';
  }
  return words.take(2).map((String word) => word[0]).join().toUpperCase();
}
