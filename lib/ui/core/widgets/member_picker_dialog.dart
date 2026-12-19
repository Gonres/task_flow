import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import 'user_avatar_icon.dart';

/// Sheet titled [title] with checkboxes for choosing people from
/// [members], such as a task's assignees or a project's members. Closes
/// with the chosen ids on Done, or with nothing when dismissed. Unless
/// [allowsNone], Done stays disabled while nobody is chosen, because every
/// task needs someone responsible.
class MemberPickerDialog extends StatefulWidget {
  const new({
    super.key,
    required this.title,
    required this.members,
    required this.selectedIds,
    this.allowsNone = false,
  });

  static const Key doneButtonKey = Key('memberPickerDoneButton');

  final String title;
  final List<User> members;
  final List<String> selectedIds;
  final bool allowsNone;

  @override
  State<MemberPickerDialog> createState() => _MemberPickerDialogState();
}

/// Remembers the ticked members until the user confirms.
class _MemberPickerDialogState extends State<MemberPickerDialog> {
  late final Set<String> _selected = <String>{...widget.selectedIds};

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(widget.title, style: theme.textTheme.titleMedium),
                ),
                TextButton(
                  key: MemberPickerDialog.doneButtonKey,
                  onPressed: _selected.isEmpty && !widget.allowsNone
                      ? null
                      : _confirm,
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: <Widget>[
                for (final User member in widget.members)
                  CheckboxListTile(
                    value: _selected.contains(member.id),
                    onChanged: (_) => _toggle(member.id),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    secondary: UserAvatarIcon(name: member.name, radius: 18),
                    title: Text(member.name),
                    subtitle: Text(member.email),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id)) {
        _selected.add(id);
      }
    });
  }

  /// Closes with the chosen ids in the order of the member list, so that
  /// names show in a stable order.
  void _confirm() {
    Navigator.of(context).pop(<String>[
      for (final User member in widget.members)
        if (_selected.contains(member.id)) member.id,
    ]);
  }
}
