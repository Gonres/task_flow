import 'package:material_ui/material_ui.dart';

import '../../core/widgets/user_avatar_icon.dart';

/// One comment: the author's initials and name, its age and its text.
class CommentTile extends StatelessWidget {
  const new({
    super.key,
    required this.authorName,
    required this.age,
    required this.text,
  });

  final String authorName;

  /// How long ago it was written, such as "5m ago".
  final String age;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        UserAvatarIcon(name: authorName, radius: 16),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: authorName,
                      style: theme.textTheme.titleSmall,
                    ),
                    TextSpan(
                      text: '  ·  $age',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(text, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
