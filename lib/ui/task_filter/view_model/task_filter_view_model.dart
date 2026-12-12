import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/member_repository.dart';
import '../../../domain/models/priority.dart';
import '../../../domain/models/task_filter.dart';
import '../../../domain/models/user.dart';

/// Holds the search and filters shared by the board and the calendar
/// (UC-08), so that switching tabs keeps them. The views listen to it and
/// show only the tasks that match [filter].
class TaskFilterViewModel extends ChangeNotifier {
  /// Starts without any criteria and loads the team for the assignee choice.
  new({required MemberRepository memberRepository, required this.user}) {
    _membersSubscription = memberRepository.streamMembers().listen((
      List<User> members,
    ) {
      _members = members;
      notifyListeners();
    });
  }

  /// The signed-in user, whom "My tasks" refers to.
  final User user;

  TaskFilter _filter = const TaskFilter();
  bool _isSearching = false;
  List<User> _members = <User>[];
  late StreamSubscription<List<User>> _membersSubscription;

  TaskFilter get filter => _filter;

  /// Whether the search field is open.
  bool get isSearching => _isSearching;

  /// Team members to filter by, sorted by name.
  List<User> get members => _members;

  /// Number of criteria other than the search text, for the badge on the
  /// filter button.
  int get filterCount {
    return (_filter.assigneeId == null ? 0 : 1) + _filter.priorities.length;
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
    super.dispose();
  }

  void _update({String? query, Set<Priority>? priorities}) {
    _filter = TaskFilter(
      query: query ?? _filter.query,
      assigneeId: _filter.assigneeId,
      priorities: priorities ?? _filter.priorities,
    );
    notifyListeners();
  }
}
