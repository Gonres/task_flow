import 'package:material_ui/material_ui.dart';

import '../view_model/task_filter_view_model.dart';
import 'active_filter_list.dart';
import 'search_standalone_field.dart';

/// The search field while searching and the chips of the active filters.
/// Takes no space when neither is shown, not even its [padding].
class TaskFilterBarPanel extends StatelessWidget {
  const new({
    super.key,
    required this.viewModel,
    this.padding = EdgeInsets.zero,
  });

  final TaskFilterViewModel viewModel;

  /// Space around the bar, applied only while the bar is visible.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final bool hasFilters = viewModel.filterCount > 0;
    if (!viewModel.isSearching && !hasFilters) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (viewModel.isSearching)
            SearchStandaloneField(
              initialQuery: viewModel.filter.query,
              onChanged: viewModel.setQuery,
              onClose: viewModel.closeSearch,
            ),
          if (viewModel.isSearching && hasFilters) const SizedBox(height: 8),
          if (hasFilters) ActiveFilterList(viewModel: viewModel),
        ],
      ),
    );
  }
}
