import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import '../../core/widgets/task_repository_scope.dart';
import '../../task_form/widgets/show_new_task_dialog.dart';
import '../view_model/home_tab.dart';
import '../view_model/home_view_model.dart';
import 'add_task_button.dart';
import 'coming_soon_placeholder.dart';
import 'home_navigation_panel.dart';
import 'home_small_pane.dart';

/// Screen shown after sign-in: today's tasks with the bottom navigation to
/// the other sections. Owns its view model, so that the state is dropped when
/// the user leaves the screen.
class HomeScreen extends StatefulWidget {
  const new({super.key, required this.user});

  final User user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Creates the view model when the screen opens and disposes it on close.
class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _viewModel = HomeViewModel(
    taskRepository: TaskRepositoryScope.of(context),
    user: widget.user,
  );

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: ListenableBuilder(listenable: _viewModel, builder: _buildScaffold),
    );
  }

  /// Returns the scaffold with the body of the selected tab. Only the today
  /// tab has content and a button to add tasks so far.
  Widget _buildScaffold(BuildContext context, Widget? child) {
    final HomeTab tab = _viewModel.selectedTab;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: tab == HomeTab.today
            ? HomeSmallPane(viewModel: _viewModel)
            : ComingSoonPlaceholder(section: tab.label),
      ),
      floatingActionButton: tab == HomeTab.today
          ? AddTaskButton(onPressed: () => _openNewTask(context))
          : null,
      bottomNavigationBar: HomeNavigationPanel(
        selectedTab: tab,
        onTabSelected: _viewModel.selectTab,
      ),
    );
  }

  /// Opens the new task form, starting on the day shown on the board.
  void _openNewTask(BuildContext context) {
    showNewTaskDialog(
      context,
      user: widget.user,
      initialDate: _viewModel.selectedDate,
    );
  }
}
