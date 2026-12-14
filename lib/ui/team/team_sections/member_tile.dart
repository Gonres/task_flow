import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import '../../../domain/models/user_role.dart';
import '../../core/widgets/user_avatar_icon.dart';

/// One team member with their workload and role. Admins get a menu on the
/// role to change it or to remove the member; everyone else just sees it.
class MemberTile extends StatelessWidget {
  const new({
    super.key,
    required this.member,
    required this.isYou,
    required this.workload,
    required this.canManage,
    required this.onRoleChanged,
    this.onRemove,
  });

  final User member;

  /// Whether this is the signed-in user, who is marked "(you)".
  final bool isYou;

  /// The member's open work in words, such as "3 open tasks · 4h".
  final String workload;

  /// Whether the menu with role changes and removal is offered.
  final bool canManage;
  final ValueChanged<UserRole> onRoleChanged;

  /// Removes the member, or null when they can't be removed, such as the
  /// signed-in admin.
  final VoidCallback? onRemove;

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
      trailing: canManage
          ? PopupMenuButton<_MemberAction>(
              tooltip: 'Manage ${member.name}',
              onSelected: _onSelected,
              itemBuilder: _buildItems,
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

  /// Returns a check-marked entry per role and, when allowed, the removal.
  List<PopupMenuEntry<_MemberAction>> _buildItems(BuildContext context) {
    return <PopupMenuEntry<_MemberAction>>[
      for (final UserRole role in UserRole.values)
        CheckedPopupMenuItem<_MemberAction>(
          value: _MemberAction(role),
          checked: member.role == role,
          child: Text(role.label),
        ),
      if (onRemove != null) ...<PopupMenuEntry<_MemberAction>>[
        const PopupMenuDivider(),
        PopupMenuItem<_MemberAction>(
          value: const _MemberAction(null),
          child: Text(
            'Remove from team',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    ];
  }

  void _onSelected(_MemberAction action) {
    final UserRole? role = action.role;
    if (role == null) {
      onRemove?.call();
    } else if (role != member.role) {
      onRoleChanged(role);
    }
  }
}

/// Menu value: the role to give, or null to remove the member. Wrapped,
/// because a popup menu treats a null value as "nothing chosen".
class const _MemberAction(final UserRole? role);
