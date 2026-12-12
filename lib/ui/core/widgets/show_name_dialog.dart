import 'package:material_ui/material_ui.dart';

import 'name_dialog.dart';

/// Asks for a name and returns it, or null when cancelled.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  required String hintText,
  required String confirmLabel,
  String initialName = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext context) {
      return NameDialog(
        title: title,
        hintText: hintText,
        confirmLabel: confirmLabel,
        initialName: initialName,
      );
    },
  );
}
