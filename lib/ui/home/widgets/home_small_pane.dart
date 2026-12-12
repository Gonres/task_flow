import 'package:material_ui/material_ui.dart';

import '../../task_filter/widgets/task_filter_bar_panel.dart';
import '../view_model/home_view_model.dart';
import 'status_filter_list.dart';
import 'task_list.dart';
import 'today_header_panel.dart';
import 'week_strip_panel.dart';

/// Today tab for phones: the header with the selected date, the week strip
/// and the status filters on the surface, and the tasks below them on a
/// slightly darker background.
class HomeSmallPane extends StatelessWidget {
  const new({super.key, required this.viewModel});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: TodayHeaderPanel(viewModel: viewModel),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: TaskFilterBarPanel(viewModel: viewModel.filterViewModel),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: WeekStripPanel(viewModel: viewModel),
        ),
        const SizedBox(height: 24),
        StatusFilterList(viewModel: viewModel),
        const SizedBox(height: 16),
        const Divider(height: 1),
        Expanded(
          child: ColoredBox(
            color: theme.colorScheme.surfaceContainerHigh,
            child: TaskList(viewModel: viewModel),
          ),
        ),
      ],
    );
  }
}
