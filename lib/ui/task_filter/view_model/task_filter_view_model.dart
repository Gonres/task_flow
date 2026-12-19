import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/member/member_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/priority.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/task_filter.dart';
import '../../../domain/models/task_type.dart';
import '../../../domain/models/user.dart';

/// Holds the search and filters shared by the board, the calendar and the
/// backlog (UC-08), so that switching tabs keeps them. The views listen to
/// it and show only the tasks that match [filter].
class TaskFilterViewModel extends ChangeNotifier {
  /// Starts without any criteria and loads the team, the projects and the
  /// task types to choose from. Project and type names also label the task
  /// cards.
  new({
    required MemberRepository memberRepository,
    required ProjectRepository projectRepository,
    required TaskRepository taskRepository,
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
    _typesSubscription = taskRepository.streamTypes().listen((
      List<TaskType> types,
    ) {
      _types = types;
      notifyListeners();
    }, onError: _ignoreError);
  }

  /// The signed-in user, whom "My tasks" refers to.
  final User user;

  TaskFilter _filter = const TaskFilter();
  bool _isSearching = false;
  List<User> _members = <User>[];
  List<Project> _projects = <Project>[];
  List<TaskType> _types = <TaskType>[];
  late StreamSubscription<List<User>> _membersSubscription;
  late StreamSubscription<List<Project>> _projectsSubscription;
  late StreamSubscription<List<TaskType>> _typesSubscription;

  TaskFilter get filter => _filter;

  /// Whether the search field is open.
  bool get isSearching => _isSearching;

  /// Members other than [user] still on the team to filter by, sorted by
  /// name. [user] has a choice of their own, and removed members are taken
  /// off every task, so filtering by them finds nothing.
  List<User> get otherMembers {
    return _members.where((User member) {
      return member.isActive && member.id != user.id;
    }).toList();
  }

  /// Number of criteria other than the search text, for the badge on the
  /// filter button.
  int get filterCount {
    return (_filter.assigneeId == null ? 0 : 1) +
        (_filter.projectId == null ? 0 : 1) +
        (_filter.typeId == null ? 0 : 1) +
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

  /// Task types to filter by, sorted by name.
  List<TaskType> get typeOptions => _types;

  /// Name of the task type with [typeId], or null when there is none or it
  /// isn't loaded yet.
  String? typeName(String? typeId) {
    for (final TaskType type in _types) {
      if (type.id == typeId) {
        return type.name;
      }
    }
    return null;
  }

  /// Colour of the task type with [typeId] as `#RRGGBB`, or null when there
  /// is none or it isn't loaded yet, for the accent on task cards.
  String? typeColorHex(String? typeId) {
    for (final TaskType type in _types) {
      if (type.id == typeId) {
        return type.colorHex;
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
      typeId: _filter.typeId,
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
      typeId: _filter.typeId,
      priorities: _filter.priorities,
    );
    notifyListeners();
  }

  /// Shows only tasks of the type with [typeId], or of any type when null.
  void setType(String? typeId) {
    _filter = TaskFilter(
      query: _filter.query,
      assigneeId: _filter.assigneeId,
      projectId: _filter.projectId,
      typeId: typeId,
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
    _typesSubscription.cancel();
    super.dispose();
  }

  /// Leaves the choices empty when members, projects or types can't be
  /// loaded. The task screens report the same connection problem
  /// themselves.
  static void _ignoreError(Object error) {}

  void _update({String? query, Set<Priority>? priorities}) {
    _filter = TaskFilter(
      query: query ?? _filter.query,
      assigneeId: _filter.assigneeId,
      projectId: _filter.projectId,
      typeId: _filter.typeId,
      priorities: priorities ?? _filter.priorities,
    );
    notifyListeners();
  }
}
