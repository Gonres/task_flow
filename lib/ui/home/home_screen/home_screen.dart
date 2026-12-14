import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/user.dart';
import '../../backlog/view_model/backlog_view_model.dart';
import '../../backlog/widgets/backlog_small_pane.dart';
import '../../calendar/calendar_pane/calendar_small_pane.dart';
import '../../calendar/view_model/calendar_view_model.dart';
import '../../core/widgets/repository_scope.dart';
import '../../task_filter/view_model/task_filter_view_model.dart';
import '../../task_form/task_dialog/show_new_task_dialog.dart';
import '../../team/team_pane/team_small_pane.dart';
import '../../team/view_model/team_view_model.dart';
import '../view_model/home_tab.dart';
import '../view_model/home_view_model.dart';
import 'add_task_button.dart';
import 'home_navigation_panel.dart';
import 'home_small_pane.dart';

/// Screen shown after sign-in: today's board, the calendar, the backlog and
/// the team,
/// with the bottom navigation between them. Owns their view models, so that
/// the state is dropped when the user leaves the screen.
class HomeScreen extends StatefulWidget {
  const new({super.key, required this.user});

  final User user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Creates the board's view model when the screen opens and the other tabs'
/// the first time they are shown, and disposes all on close.
class _HomeScreenState extends State<HomeScreen> {
  late final TaskFilterViewModel _filterViewModel = TaskFilterViewModel(
    memberRepository: RepositoryScope.membersOf(context),
    projectRepository: RepositoryScope.projectsOf(context),
    taskRepository: RepositoryScope.tasksOf(context),
    user: widget.user,
  );
  late final HomeViewModel _viewModel = HomeViewModel(
    taskRepository: RepositoryScope.tasksOf(context),
    filterViewModel: _filterViewModel,
    user: widget.user,
  );

  CalendarViewModel? _calendarViewModel;

  /// The calendar's view model, created on first use so that its tasks only
  /// load once somebody opens the calendar.
  CalendarViewModel get _calendar {
    return _calendarViewModel ??= CalendarViewModel(
      taskRepository: RepositoryScope.tasksOf(context),
      filterViewModel: _filterViewModel,
      user: widget.user,
    );
  }

  BacklogViewModel? _backlogViewModel;

  /// The backlog's view model, created on first use so that all tasks only
  /// load once somebody opens the backlog.
  BacklogViewModel get _backlog {
    return _backlogViewModel ??= BacklogViewModel(
      taskRepository: RepositoryScope.tasksOf(context),
      filterViewModel: _filterViewModel,
      user: widget.user,
    );
  }

  TeamViewModel? _teamViewModel;

  /// The team tab's view model, created on first use.
  TeamViewModel get _team {
    return _teamViewModel ??= TeamViewModel(
      memberRepository: RepositoryScope.membersOf(context),
      projectRepository: RepositoryScope.projectsOf(context),
      taskRepository: RepositoryScope.tasksOf(context),
      user: widget.user,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _calendarViewModel?.dispose();
    _backlogViewModel?.dispose();
    _teamViewModel?.dispose();
    _filterViewModel.dispose();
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

  /// Returns the scaffold with the body of the selected tab. Every tab but
  /// the team gets the button to add tasks.
  Widget _buildScaffold(BuildContext context, Widget? child) {
    final HomeTab tab = _viewModel.selectedTab;

    return Scaffold(
      body: SafeArea(bottom: false, child: _buildTab(tab)),
      floatingActionButton: tab != HomeTab.team
          ? AddTaskButton(onPressed: () => _openNewTask(context, tab))
          : null,
      bottomNavigationBar: HomeNavigationPanel(
        selectedTab: tab,
        onTabSelected: _viewModel.selectTab,
      ),
    );
  }

  /// Returns the body of [tab].
  Widget _buildTab(HomeTab tab) {
    switch (tab) {
      case HomeTab.today:
        return HomeSmallPane(viewModel: _viewModel);
      case HomeTab.calendar:
        return ListenableBuilder(
          listenable: _calendar,
          builder: (BuildContext context, Widget? child) {
            return CalendarSmallPane(viewModel: _calendar);
          },
        );
      case HomeTab.team:
        return ListenableBuilder(
          listenable: _team,
          builder: (BuildContext context, Widget? child) {
            return TeamSmallPane(viewModel: _team);
          },
        );
      case HomeTab.backlog:
        return ListenableBuilder(
          listenable: _backlog,
          builder: (BuildContext context, Widget? child) {
            return BacklogSmallPane(viewModel: _backlog);
          },
        );
    }
  }

  /// Opens the new task form, starting on the day selected in [tab], or on
  /// today from the backlog, which has no selected day.
  void _openNewTask(BuildContext context, HomeTab tab) {
    showNewTaskDialog(
      context,
      user: widget.user,
      initialDate: switch (tab) {
        HomeTab.calendar => _calendar.selectedDate,
        HomeTab.backlog => _viewModel.today,
        HomeTab.today || HomeTab.team => _viewModel.selectedDate,
      },
    );
  }
}
