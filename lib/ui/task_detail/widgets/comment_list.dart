import 'package:material_ui/material_ui.dart';

import '../../../domain/models/comment.dart';
import 'comment_tile.dart';

/// The task's comments, oldest first, under a heading with their count.
class CommentList extends StatelessWidget {
  const new({
    super.key,
    required this.comments,
    required this.authorName,
    required this.ageOf,
  });

  final List<Comment> comments;

  /// Returns the name of the member with the given id.
  final String Function(String authorId) authorName;

  /// Returns how long ago a comment was written.
  final String Function(Comment comment) ageOf;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          comments.isEmpty ? 'Comments' : 'Comments ${comments.length}',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (comments.isEmpty)
          Text(
            'No comments yet. Share an observation or a handoff note.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        for (final Comment comment in comments)
          Padding(
            key: ValueKey<String>(comment.id),
            padding: const EdgeInsets.only(bottom: 16),
            child: CommentTile(
              authorName: authorName(comment.authorId),
              age: ageOf(comment),
              text: comment.text,
            ),
          ),
      ],
    );
  }
}
