import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import '../../core/widgets/user_avatar_icon.dart';

/// A member an admin removed from the team, dimmed, with a button to bring
/// them back for admins.
class RemovedMemberTile extends StatelessWidget {
  const new({super.key, required this.member, this.onRestore});

  final User member;

  /// Restores the member, or null when the user may not.
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color muted = theme.colorScheme.onSurfaceVariant;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Opacity(
        opacity: 0.5,
        child: UserAvatarIcon(name: member.name, radius: 20),
      ),
      title: Text(member.name, style: TextStyle(color: muted)),
      subtitle: const Text('Removed'),
      trailing: onRestore == null
          ? null
          : TextButton(
              onPressed: onRestore,
              child: Text('Restore', semanticsLabel: 'Restore ${member.name}'),
            ),
    );
  }
}
