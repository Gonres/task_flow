import 'package:material_ui/material_ui.dart';

import '../../../domain/models/project.dart';

/// One project with how many people are in it. Archived ones are dimmed.
/// Admins get a menu to choose its members, rename, archive or restore it.
class ProjectTile extends StatelessWidget {
  const new({
    super.key,
    required this.project,
    required this.memberCountLabel,
    required this.canEdit,
    required this.onEditMembers,
    required this.onRename,
    required this.onToggleArchived,
  });

  final Project project;

  /// How many people are in the project, such as "3 members".
  final String memberCountLabel;
  final bool canEdit;
  final VoidCallback onEditMembers;
  final VoidCallback onRename;
  final VoidCallback onToggleArchived;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color? muted = project.isArchived
        ? theme.colorScheme.onSurfaceVariant
        : null;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        project.isArchived ? Icons.inventory_2_outlined : Icons.folder_outlined,
        color: muted,
      ),
      title: Text(project.name, style: TextStyle(color: muted)),
      subtitle: Text(
        project.isArchived ? '$memberCountLabel · Archived' : memberCountLabel,
      ),
      trailing: canEdit
          ? PopupMenuButton<VoidCallback>(
              tooltip: 'Edit ${project.name}',
              onSelected: (VoidCallback action) => action(),
              itemBuilder: (BuildContext context) {
                return <PopupMenuEntry<VoidCallback>>[
                  PopupMenuItem<VoidCallback>(
                    value: onEditMembers,
                    child: const Text('Members'),
                  ),
                  PopupMenuItem<VoidCallback>(
                    value: onRename,
                    child: const Text('Rename'),
                  ),
                  PopupMenuItem<VoidCallback>(
                    value: onToggleArchived,
                    child: Text(project.isArchived ? 'Restore' : 'Archive'),
                  ),
                ];
              },
            )
          : null,
    );
  }
}
