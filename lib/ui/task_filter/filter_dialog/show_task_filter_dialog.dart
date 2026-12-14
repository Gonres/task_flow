import 'package:material_ui/material_ui.dart';

import '../view_model/task_filter_view_model.dart';
import 'task_filter_dialog.dart';

/// Opens the filter sheet for [viewModel].
Future<void> showTaskFilterDialog(
  BuildContext context,
  TaskFilterViewModel viewModel,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => TaskFilterDialog(viewModel: viewModel),
  );
}
