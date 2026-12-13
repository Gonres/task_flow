import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/project_repository.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task_repository.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../../domain/models/user_role.dart';
import '../../../domain/models/workload.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/workload_by_member.dart';
import '../../core/format/format_minutes.dart';
import '../../core/run_guarded.dart';
import 'team_section.dart';

/// Holds the team tab's state (UC-10): members with their roles and
/// workload for the coming week, projects and workflow statuses. Everyone can see them; only admins can change
/// them. The database enforces that too, so the checks here only keep the
/// screen honest.
class TeamViewModel extends ChangeNotifier {
  /// Starts on the members section and listens to all three lists and to
  /// the tasks of the seven days from [today], which defaults to the current
  /// date and can be fixed in tests.
  new({
    required this._memberRepository,
    required this._projectRepository,
    required this._taskRepository,
    required this.user,
    DateTime? today,
  }) {
    final DateTime first = dateOnly(today ?? DateTime.now());
    _subscriptions.addAll(<StreamSubscription<Object>>[
      _memberRepository.streamMembers().listen((List<User> members) {
        _members = members;
        notifyListeners();
      }, onError: _onLoadError),
      _projectRepository.streamProjects().listen((List<Project> projects) {
        _projects = projects;
        notifyListeners();
      }, onError: _onLoadError),
      _taskRepository.streamStatuses().listen((List<TaskStatus> statuses) {
        _statuses = statuses;
        notifyListeners();
      }, onError: _onLoadError),
      _taskRepository
          .streamScheduledTasksBetween(
            first: first,
            last: DateTime(first.year, first.month, first.day + 6),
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

  final List<StreamSubscription<Object>> _subscriptions =
      <StreamSubscription<Object>>[];
  TeamSection _section = TeamSection.members;
  List<User> _members = <User>[];
  List<Project> _projects = <Project>[];
  List<TaskStatus> _statuses = <TaskStatus>[];
  List<ScheduledTask> _week = <ScheduledTask>[];
  String? _loadError;

  TeamSection get section => _section;

  /// Why part of the team couldn't be loaded, or null.
  String? get loadError => _loadError;
  List<User> get members => _members;
  List<TaskStatus> get statuses => _statuses;

  /// Projects with the active ones first, each group sorted by name.
  List<Project> get projects {
    return <Project>[
      ..._projects.where((Project p) => !p.isArchived),
      ..._projects.where((Project p) => p.isArchived),
    ];
  }

  /// Unfinished work of [member] in the coming seven days.
  Workload workloadOf(User member) {
    final Set<String> doneIds = <String>{
      for (final TaskStatus status in _statuses)
        if (status.isDone) status.id,
    };
    return workloadByMember(_week, doneIds)[member.id] ?? const Workload();
  }

  /// The workload of [member] in words, such as "3 open tasks · 4h 30m
  /// this week", for oversight of who has too much (UC-10).
  String workloadLabel(User member) {
    final Workload workload = workloadOf(member);
    if (workload.taskCount == 0) {
      return 'No open tasks this week';
    }
    final String tasks = workload.taskCount == 1
        ? '1 open task'
        : '${workload.taskCount} open tasks';
    return '$tasks · ${formatMinutes(workload.minutes)} this week';
  }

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
