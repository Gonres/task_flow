import 'package:material_ui/material_ui.dart';

import '../view_model/home_view_model.dart';
import 'add_status_dialog.dart';

/// Asks for a status name, adds it to the board's workflow through
/// [viewModel] and tells the user whether that worked.
Future<void> showAddStatusDialog(
  BuildContext context,
  HomeViewModel viewModel,
) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String? name = await showDialog<String>(
    context: context,
    builder: (BuildContext context) => const AddStatusDialog(),
  );
  if (name == null) {
    return;
  }
  final String? error = await viewModel.addStatus(name);
  messenger.showSnackBar(
    SnackBar(content: Text(error ?? 'Added "${name.trim()}"')),
  );
}
