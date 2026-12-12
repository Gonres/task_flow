import 'package:material_ui/material_ui.dart';

import '../../../domain/models/task_status.dart';

/// One workflow status with whether it's built in and whether it counts as
/// finished. Admins get a menu to rename it, and to delete custom ones.
class StatusTile extends StatelessWidget {
  const new({
    super.key,
    required this.status,
    required this.canEdit,
    required this.onRename,
    required this.onDelete,
  });

  final TaskStatus status;
  final bool canEdit;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final List<String> notes = <String>[
      if (status.isDefault) 'Built in' else 'Custom',
      if (status.isDone) 'counts as finished',
    ];

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.view_kanban_outlined),
      title: Text(status.name),
      subtitle: Text(notes.join(' · ')),
      trailing: canEdit
          ? PopupMenuButton<VoidCallback>(
              tooltip: 'Edit ${status.name}',
              onSelected: (VoidCallback action) => action(),
              itemBuilder: (BuildContext context) {
                return <PopupMenuEntry<VoidCallback>>[
                  PopupMenuItem<VoidCallback>(
                    value: onRename,
                    child: const Text('Rename'),
                  ),
                  if (!status.isDefault)
                    PopupMenuItem<VoidCallback>(
                      value: onDelete,
                      child: const Text('Delete'),
                    ),
                ];
              },
            )
          : null,
    );
  }
}
