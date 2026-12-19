import 'package:material_ui/material_ui.dart';

import '../../../domain/models/project.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../../domain/models/user_role.dart';
import '../../core/widgets/member_picker_dialog.dart';
import '../../core/widgets/show_confirm_dialog.dart';
import '../../core/widgets/show_name_dialog.dart';
import '../team_sections/member_tile.dart';
import '../team_sections/project_tile.dart';
import '../team_sections/removed_member_tile.dart';
import '../team_sections/status_tile.dart';
import '../view_model/team_section.dart';
import '../view_model/team_view_model.dart';
import 'team_progress_panel.dart';
import 'team_section_switch.dart';

/// Team tab for phones (M-06, UC-10): the team's progress this week, then
/// members with their roles, projects and workflow statuses. Admins can change them; members see them read-only,
/// with a note saying who can.
class TeamSmallPane extends StatelessWidget {
  const new({super.key, required this.viewModel});

  static const Key newProjectButtonKey = Key('newProjectButton');

  final TeamViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      children: <Widget>[
        Text('Team', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 4),
        Text(
          viewModel.isAdmin
              ? 'You’re an admin. Changes apply to everyone right away.'
              : 'Only admins can change roles, projects, project members '
                    'and statuses.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (viewModel.loadError != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            viewModel.loadError!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 16),
        TeamProgressPanel(
          progress: viewModel.weekProgress,
          label: viewModel.progressLabel,
        ),
        const SizedBox(height: 16),
        TeamSectionSwitch(
          section: viewModel.section,
          onChanged: viewModel.selectSection,
        ),
        const SizedBox(height: 8),
        ..._buildSection(context),
      ],
    );
  }

  /// Returns the rows of the selected section.
  List<Widget> _buildSection(BuildContext context) {
    switch (viewModel.section) {
      case TeamSection.members:
        return _buildMembers(context);
      case TeamSection.projects:
        return _buildProjects(context);
      case TeamSection.statuses:
        return _buildStatuses(context);
    }
  }

  /// Returns one row per member, with a menu for admins to change roles
  /// and remove members, followed by the removed members.
  List<Widget> _buildMembers(BuildContext context) {
    final List<User> removed = viewModel.removedMembers;
    return <Widget>[
      for (final User member in viewModel.members)
        MemberTile(
          key: ValueKey<String>(member.id),
          member: member,
          isYou: viewModel.isCurrentUser(member),
          workload: viewModel.workloadLabel(member),
          canManage: viewModel.isAdmin,
          onRoleChanged: (UserRole role) {
            _report(context, viewModel.changeRole(member, role));
          },
          onRemove: viewModel.isCurrentUser(member)
              ? null
              : () => _removeMember(context, member),
        ),
      if (removed.isNotEmpty) ...<Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 4),
          child: Text(
            'Removed · ${removed.length}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        for (final User member in removed)
          RemovedMemberTile(
            key: ValueKey<String>('removed-${member.id}'),
            member: member,
            onRestore: viewModel.isAdmin
                ? () => _report(context, viewModel.restoreMember(member))
                : null,
          ),
      ],
    ];
  }

  /// Asks before removing [member], because they lose access right away and
  /// their tasks change hands.
  Future<void> _removeMember(BuildContext context, User member) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Remove ${member.name}?',
      message:
          'They can no longer sign in or see the team’s tasks. Tasks only '
          'they were assigned to move to you. You can restore them later.',
      confirmLabel: 'Remove',
    );
    if (confirmed && context.mounted) {
      await _report(context, viewModel.removeMember(member));
    }
  }

  /// Returns the projects, active first, with a create button for admins.
  List<Widget> _buildProjects(BuildContext context) {
    final List<Project> projects = viewModel.projects;
    return <Widget>[
      if (viewModel.isAdmin)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: OutlinedButton.icon(
            key: newProjectButtonKey,
            onPressed: () => _createProject(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('New project'),
          ),
        ),
      if (projects.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'No projects yet.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      for (final Project project in projects)
        ProjectTile(
          key: ValueKey<String>(project.id),
          project: project,
          memberCountLabel: viewModel.memberCountLabel(project),
          canEdit: viewModel.isAdmin,
          onEditMembers: () => _editProjectMembers(context, project),
          onRename: () => _renameProject(context, project),
          onToggleArchived: () {
            _report(context, viewModel.toggleArchived(project));
          },
        ),
    ];
  }

  /// Returns the workflow statuses in order.
  List<Widget> _buildStatuses(BuildContext context) {
    return <Widget>[
      for (final TaskStatus status in viewModel.statuses)
        StatusTile(
          key: ValueKey<String>(status.id),
          status: status,
          canEdit: viewModel.isAdmin,
          onRename: () => _renameStatus(context, status),
          onDelete: () => _deleteStatus(context, status),
        ),
    ];
  }

  /// Asks for a name and creates the project.
  Future<void> _createProject(BuildContext context) async {
    final String? name = await showNameDialog(
      context,
      title: 'New project',
      hintText: 'e.g. Mobile App',
      confirmLabel: 'Create',
    );
    if (name != null && context.mounted) {
      await _report(context, viewModel.createProject(name));
    }
  }

  /// Offers the team's members and makes the ticked ones the members of
  /// [project]. A project may have nobody in it.
  Future<void> _editProjectMembers(
    BuildContext context,
    Project project,
  ) async {
    final List<String>? picked = await showModalBottomSheet<List<String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return MemberPickerDialog(
          title: '${project.name} members',
          members: viewModel.members,
          selectedIds: viewModel.memberIdsOf(project),
          allowsNone: true,
        );
      },
    );
    if (picked != null && context.mounted) {
      await _report(context, viewModel.updateProjectMembers(project, picked));
    }
  }

  /// Asks for a new name for [project].
  Future<void> _renameProject(BuildContext context, Project project) async {
    final String? name = await showNameDialog(
      context,
      title: 'Rename project',
      hintText: 'Project name',
      confirmLabel: 'Rename',
      initialName: project.name,
    );
    if (name != null && context.mounted) {
      await _report(context, viewModel.renameProject(project, name));
    }
  }

  /// Asks for a new name for [status].
  Future<void> _renameStatus(BuildContext context, TaskStatus status) async {
    final String? name = await showNameDialog(
      context,
      title: 'Rename status',
      hintText: 'Status name',
      confirmLabel: 'Rename',
      initialName: status.name,
    );
    if (name != null && context.mounted) {
      await _report(context, viewModel.renameStatus(status, name));
    }
  }

  /// Asks before deleting [status], because its tasks move back to the
  /// first column for everyone.
  Future<void> _deleteStatus(BuildContext context, TaskStatus status) async {
    final String firstStatus = viewModel.statuses.first.name;
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Delete "${status.name}"?',
      message: 'Its tasks move to "$firstStatus" for the whole team.',
      confirmLabel: 'Delete',
    );
    if (confirmed && context.mounted) {
      await _report(context, viewModel.deleteStatus(status));
    }
  }

  /// Waits for [result] and shows its error in a snack bar, if any.
  Future<void> _report(BuildContext context, Future<String?> result) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String? error = await result;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }
}
