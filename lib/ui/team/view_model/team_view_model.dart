import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/member/member_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/progress.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/project_membership.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../../domain/models/user_role.dart';
import '../../../domain/models/workload.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/progress_of.dart';
import '../../../domain/services/workload_by_member.dart';
import '../../core/format/format_workload.dart';
import '../../core/run_guarded.dart';
import 'team_section.dart';

/// Holds the team tab's state (UC-10): the team's progress this week,
/// members with their roles and workload for the coming week, removed
/// members, projects with their members, and workflow statuses. Everyone can see them; only
/// admins can change them. The database enforces that too, so the checks here only keep the
/// screen honest.
class TeamViewModel extends ChangeNotifier {
  /// Starts on the members section and listens to all three lists and to
  /// the tasks from Monday of this week to six days after [today], which
  /// covers both this week's progress and the coming week's workload.
  /// [today] defaults to the current date and can be fixed in tests.
  new({
    required this._memberRepository,
    required this._projectRepository,
    required this._taskRepository,
    required this.user,
    DateTime? today,
  }) : _today = dateOnly(today ?? DateTime.now()) {
    _subscriptions.addAll(<StreamSubscription<Object>>[
      _memberRepository.streamMembers().listen((List<User> members) {
        _members = members;
        notifyListeners();
      }, onError: _onLoadError),
      _projectRepository.streamProjects().listen((List<Project> projects) {
        _projects = projects;
        notifyListeners();
      }, onError: _onLoadError),
      _projectRepository.streamMemberships().listen((
        List<ProjectMembership> memberships,
      ) {
        _memberships = memberships;
        notifyListeners();
      }, onError: _onLoadError),
      _taskRepository.streamStatuses().listen((List<TaskStatus> statuses) {
        _statuses = statuses;
        notifyListeners();
      }, onError: _onLoadError),
      _taskRepository
          .streamScheduledTasksBetween(
            first: _monday,
            last: DateTime(_today.year, _today.month, _today.day + 6),
          )
          .listen((List<ScheduledTask> week) {
            _week = week;
            notifyListeners();
          }, onError: _onLoadError),
    ]);
  }

  static const String _adminsOnly = 'Only admins can change this.';

  final MemberRepository _memberRepository;
  final ProjectRepository _projectRepository;
  final TaskRepository _taskRepository;

  /// The signed-in user.
  final User user;

  /// Whether [member] is the signed-in user, who is marked as "you" and
  /// can't remove themselves from the team.
  bool isCurrentUser(User member) => member.id == user.id;

  final DateTime _today;

  final List<StreamSubscription<Object>> _subscriptions =
      <StreamSubscription<Object>>[];
  TeamSection _section = TeamSection.members;
  List<User> _members = <User>[];
  List<Project> _projects = <Project>[];
  List<ProjectMembership> _memberships = <ProjectMembership>[];
  List<TaskStatus> _statuses = <TaskStatus>[];
  List<ScheduledTask> _week = <ScheduledTask>[];
  String? _loadError;

  TeamSection get section => _section;

  /// Why part of the team couldn't be loaded, or null.
  String? get loadError => _loadError;

  /// Members still on the team.
  List<User> get members {
    return _members.where((User member) => member.isActive).toList();
  }

  /// Members an admin removed, who can be restored.
  List<User> get removedMembers {
    return _members.where((User member) => !member.isActive).toList();
  }

  List<TaskStatus> get statuses => _statuses;

  /// Projects with the active ones first, each group sorted by name.
  List<Project> get projects {
    return <Project>[
      ..._projects.where((Project p) => !p.isArchived),
      ..._projects.where((Project p) => p.isArchived),
    ];
  }

  /// Ids of the members of [project], who see its tasks and can be
  /// assigned to them.
  List<String> memberIdsOf(Project project) {
    return <String>[
      for (final ProjectMembership m in _memberships)
        if (m.projectId == project.id) m.userId,
    ];
  }

  /// How many people are in [project], such as "3 members".
  String memberCountLabel(Project project) {
    final int count = memberIdsOf(project).length;
    return count == 1 ? '1 member' : '$count members';
  }

  /// Unfinished work of [member] in the coming seven days.
  Workload workloadOf(User member) {
    final Iterable<ScheduledTask> coming = _week.where((ScheduledTask s) {
      return !s.occurrence.date.isBefore(_today);
    });
    return workloadByMember(coming, _doneStatusIds)[member.id] ??
        const Workload();
  }

  /// Tasks of this week, Monday to Sunday, and how many are finished, for
  /// an overview of the team's progress.
  Progress get weekProgress {
    final DateTime nextMonday = DateTime(
      _monday.year,
      _monday.month,
      _monday.day + 7,
    );
    final Iterable<ScheduledTask> thisWeek = _week.where((ScheduledTask s) {
      return s.occurrence.date.isBefore(nextMonday);
    });
    return progressOf(thisWeek, _doneStatusIds);
  }

  /// This week's progress in words, such as "14 of 18 tasks done this week".
  String get progressLabel {
    final Progress progress = weekProgress;
    if (progress.total == 0) {
      return 'No tasks this week';
    }
    final String tasks = progress.total == 1 ? 'task' : 'tasks';
    return '${progress.done} of ${progress.total} $tasks done this week';
  }

  /// The workload of [member] in words, such as "3 open tasks · 4h 30m
  /// this week", for oversight of who has too much (UC-10).
  String workloadLabel(User member) => formatWorkload(workloadOf(member));

  /// Whether the signed-in user is an admin, according to the member list,
  /// because sign-in alone doesn't know the role.
  bool get isAdmin {
    return _members.any(
      (User member) => member.id == user.id && member.isAdmin,
    );
  }

  void selectSection(TeamSection section) {
    _section = section;
    notifyListeners();
  }

  /// Gives [member] the [role]. Returns the error to show, or null on
  /// success.
  Future<String?> changeRole(User member, UserRole role) async {
    if (!isAdmin) {
      return _adminsOnly;
    }
    if (member.role == role) {
      return null;
    }
    return runGuarded(() {
      return _memberRepository.updateRole(userId: member.id, role: role);
    });
  }

  /// Removes [member] from the team. Their tasks without other assignees
  /// move to the signed-in admin. Returns the error to show, or null on
  /// success.
  Future<String?> removeMember(User member) async {
    if (!isAdmin) {
      return _adminsOnly;
    }
    if (member.id == user.id) {
      return 'You can’t remove yourself from the team.';
    }
    return runGuarded(() {
      return _memberRepository.updateMemberActive(
        userId: member.id,
        isActive: false,
      );
    });
  }

  /// Brings the removed [member] back onto the team. Returns the error to
  /// show, or null on success.
  Future<String?> restoreMember(User member) async {
    if (!isAdmin) {
      return _adminsOnly;
    }
    return runGuarded(() {
      return _memberRepository.updateMemberActive(
        userId: member.id,
        isActive: true,
      );
    });
  }

  /// Adds a project named [name]. Returns the error to show, or null on
  /// success.
  Future<String?> createProject(String name) async {
    final String? error = _checkName(name);
    if (error != null) {
      return error;
    }
    return runGuarded(() {
      return _projectRepository.createProject(name: name.trim());
    });
  }

  /// Renames [project] to [name]. Returns the error to show, or null on
  /// success.
  Future<String?> renameProject(Project project, String name) async {
    final String? error = _checkName(name);
    if (error != null) {
      return error;
    }
    return runGuarded(() {
      return _projectRepository.renameProject(
        projectId: project.id,
        name: name.trim(),
      );
    });
  }

  /// Archives [project], or restores it when it's archived. Returns the
  /// error to show, or null on success.
  Future<String?> toggleArchived(Project project) async {
    if (!isAdmin) {
      return _adminsOnly;
    }
    return runGuarded(() {
      return _projectRepository.updateProjectArchived(
        projectId: project.id,
        isArchived: !project.isArchived,
      );
    });
  }

  /// Makes the members with [userIds] the members of [project], adding the
  /// new ones and taking the others off. People taken off lose sight of the
  /// project's tasks; tasks only they were assigned to move to the signed-in
  /// admin. Returns the error to show, or null on success.
  Future<String?> updateProjectMembers(
    Project project,
    List<String> userIds,
  ) async {
    if (!isAdmin) {
      return _adminsOnly;
    }
    final Set<String> current = memberIdsOf(project).toSet();
    final Set<String> wanted = userIds.toSet();
    return runGuarded(() async {
      for (final String userId in wanted.difference(current)) {
        await _updateMembership(project, userId, isMember: true);
      }
      for (final String userId in current.difference(wanted)) {
        await _updateMembership(project, userId, isMember: false);
      }
    });
  }

  /// Renames [status] to [name], refusing names another status already
  /// has. Returns the error to show, or null on success.
  Future<String?> renameStatus(TaskStatus status, String name) async {
    final String? error = _checkName(name);
    if (error != null) {
      return error;
    }
    final String trimmed = name.trim();
    final bool taken = _statuses.any((TaskStatus other) {
      return other.id != status.id &&
          other.name.toLowerCase() == trimmed.toLowerCase();
    });
    if (taken) {
      return 'A status named "$trimmed" already exists';
    }
    return runGuarded(() {
      return _taskRepository.renameStatus(statusId: status.id, name: trimmed);
    });
  }

  /// Deletes the custom [status]; its tasks move to the first status.
  /// Returns the error to show, or null on success.
  Future<String?> deleteStatus(TaskStatus status) async {
    if (!isAdmin) {
      return _adminsOnly;
    }
    if (status.isDefault) {
      return 'Default statuses can’t be deleted.';
    }
    return runGuarded(() => _taskRepository.deleteStatus(status.id));
  }

  @override
  void dispose() {
    for (final StreamSubscription<Object> subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  Future<void> _updateMembership(
    Project project,
    String userId, {
    required bool isMember,
  }) {
    return _projectRepository.updateMembership(
      projectId: project.id,
      userId: userId,
      isMember: isMember,
    );
  }

  /// Monday of the week with today.
  DateTime get _monday {
    return DateTime(_today.year, _today.month, _today.day - _today.weekday + 1);
  }

  /// Ids of the statuses that count as finished.
  Set<String> get _doneStatusIds {
    return <String>{
      for (final TaskStatus status in _statuses)
        if (status.isDone) status.id,
    };
  }

  /// Shows the message of a `RepositoryException`, or a generic one for
  /// other errors, so that internals aren't shown to the user.
  void _onLoadError(Object error) {
    _loadError = error is RepositoryException
        ? error.message
        : 'The team could not be loaded. Please try again.';
    notifyListeners();
  }

  /// Returns why [name] can't be used, or null when it can: the user must be
  /// an admin and the name must not be blank.
  String? _checkName(String name) {
    if (!isAdmin) {
      return _adminsOnly;
    }
    if (name.trim().isEmpty) {
      return 'Enter a name';
    }
    return null;
  }
}
