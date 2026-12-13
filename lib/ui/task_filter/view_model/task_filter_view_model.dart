import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/project_repository.dart';
import '../../../domain/models/priority.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/task_filter.dart';
import '../../../domain/models/user.dart';

/// Holds the search and filters shared by the board and the calendar
/// (UC-08), so that switching tabs keeps them. The views listen to it and
/// show only the tasks that match [filter].
class TaskFilterViewModel extends ChangeNotifier {
  /// Starts without any criteria and loads the team and the projects to
  /// choose from. The project names also label the task cards.
  new({
    required MemberRepository memberRepository,
    required ProjectRepository projectRepository,
    required this.user,
  }) {
    _membersSubscription = memberRepository.streamMembers().listen((
      List<User> members,
    ) {
      _members = members;
      notifyListeners();
    }, onError: _ignoreError);
    _projectsSubscription = projectRepository.streamProjects().listen((
      List<Project> projects,
    ) {
      _projects = projects;
      notifyListeners();
    }, onError: _ignoreError);
  }

  /// The signed-in user, whom "My tasks" refers to.
  final User user;

  TaskFilter _filter = const TaskFilter();
  bool _isSearching = false;
  List<User> _members = <User>[];
  List<Project> _projects = <Project>[];
  late StreamSubscription<List<User>> _membersSubscription;
  late StreamSubscription<List<Project>> _projectsSubscription;

  TaskFilter get filter => _filter;

  /// Whether the search field is open.
  bool get isSearching => _isSearching;

  /// Team members to filter by, sorted by name.
  List<User> get members => _members;

  /// Number of criteria other than the search text, for the badge on the
  /// filter button.
  int get filterCount {
    return (_filter.assigneeId == null ? 0 : 1) +
        (_filter.projectId == null ? 0 : 1) +
        _filter.priorities.length;
  }

  /// Active projects to filter by, sorted by name.
  List<Project> get projectOptions {
    return _projects.where((Project p) => !p.isArchived).toList();
  }

  /// Name of the project with [projectId], archived ones included, or null
  /// when there is none or it isn't loaded yet.
  String? projectName(String? projectId) {
    for (final Project project in _projects) {
      if (project.id == projectId) {
        return project.name;
      }
    }
    return null;
  }

  /// Label of the assignee criterion: "My tasks" for the signed-in user,
  /// otherwise the member's name, or null when there is none.
  String? get assigneeLabel {
    final String? id = _filter.assigneeId;
    if (id == null) {
      return null;
    }
    if (id == user.id) {
      return 'My tasks';
    }
    for (final User member in _members) {
      if (member.id == id) {
        return member.name;
      }
    }
    return 'One member';
  }

  void openSearch() {
    _isSearching = true;
    notifyListeners();
  }

  /// Closes the search field and drops its text, so that a hidden search
  /// can't keep hiding tasks.
  void closeSearch() {
    _isSearching = false;
    _update(query: '');
  }

  void setQuery(String query) => _update(query: query);

  /// Shows only tasks of the member with [userId], or of anybody when null.
  void setAssignee(String? userId) {
    _filter = TaskFilter(
      query: _filter.query,
      assigneeId: userId,
      projectId: _filter.projectId,
      priorities: _filter.priorities,
    );
    notifyListeners();
  }

  /// Shows only tasks in the project with [projectId], or in any project
  /// when null.
  void setProject(String? projectId) {
    _filter = TaskFilter(
      query: _filter.query,
      assigneeId: _filter.assigneeId,
      projectId: projectId,
      priorities: _filter.priorities,
    );
    notifyListeners();
  }

  /// Adds [priority] to the shown priorities, or removes it when present.
  void togglePriority(Priority priority) {
    final Set<Priority> priorities = <Priority>{..._filter.priorities};
    if (!priorities.remove(priority)) {
      priorities.add(priority);
    }
    _update(priorities: priorities);
  }

  /// Drops every criterion and closes the search.
  void clear() {
    _filter = const TaskFilter();
    _isSearching = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _membersSubscription.cancel();
    _projectsSubscription.cancel();
    super.dispose();
  }

  /// Leaves the choices empty when members or projects can't be loaded. The
  /// board and calendar report the same connection problem themselves.
  static void _ignoreError(Object error) {}

  void _update({String? query, Set<Priority>? priorities}) {
    _filter = TaskFilter(
      query: query ?? _filter.query,
      assigneeId: _filter.assigneeId,
      projectId: _filter.projectId,
      priorities: priorities ?? _filter.priorities,
    );
    notifyListeners();
  }
}
