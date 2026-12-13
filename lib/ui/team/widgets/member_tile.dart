import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import '../../../domain/models/user_role.dart';
import '../../core/widgets/user_avatar_icon.dart';

/// One team member with their workload and role. Admins get a menu on the
/// role to change it; everyone else just sees it.
class MemberTile extends StatelessWidget {
  const new({
    super.key,
    required this.member,
    required this.isYou,
    required this.workload,
    required this.canChangeRole,
    required this.onRoleChanged,
  });

  final User member;

  /// Whether this is the signed-in user, who is marked "(you)".
  final bool isYou;

  /// The member's open work in words, such as "3 open tasks · 4h".
  final String workload;
  final bool canChangeRole;
  final ValueChanged<UserRole> onRoleChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Text roleText = Text(
      member.role.label,
      style: theme.textTheme.labelLarge?.copyWith(
        color: member.isAdmin
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
    );

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: UserAvatarIcon(name: member.name, radius: 20),
      title: Text(isYou ? '${member.name} (you)' : member.name),
      subtitle: Text(workload),
      trailing: canChangeRole
          ? PopupMenuButton<UserRole>(
              tooltip: 'Change role of ${member.name}',
              initialValue: member.role,
              onSelected: onRoleChanged,
              itemBuilder: (BuildContext context) {
                return <PopupMenuEntry<UserRole>>[
                  for (final UserRole role in UserRole.values)
                    PopupMenuItem<UserRole>(
                      value: role,
                      child: Text(role.label),
                    ),
                ];
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  roleText,
                  const Icon(Icons.expand_more_rounded, size: 20),
                ],
              ),
            )
          : roleText,
    );
  }
}
