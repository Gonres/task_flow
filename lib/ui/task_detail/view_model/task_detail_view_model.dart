import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/member/member_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/comment.dart';
import '../../../domain/models/escalation.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/project_membership.dart';
import '../../../domain/models/recurrence_frequency.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/subtask.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/task_type.dart';
import '../../../domain/models/user.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/task_permissions.dart';
import '../../core/format/format_escalation_note.dart';
import '../../core/format/format_long_date.dart';
import '../../core/format/format_relative_time.dart';
import '../../core/run_guarded.dart';

/// Holds the state of one task on one day: its status on that day (UC-04),
/// assignees (UC-02), subtasks (UC-05) and comments (UC-06). Listens to the
/// repositories, so that edits by teammates show up while the screen is open.
class TaskDetailViewModel extends ChangeNotifier {
  /// Shows the task with [taskId] as scheduled on [date]. [now] returns the
  /// current time for comment ages and can be fixed in tests.
  new({
    required this._taskRepository,
    required MemberRepository memberRepository,
    required ProjectRepository projectRepository,
    required this.user,
    required this.taskId,
    required DateTime date,
    DateTime Function()? now,
  }) : date = dateOnly(date),
       _now = now ?? DateTime.now {
    _subscriptions.addAll(<StreamSubscription<Object>>[
      _taskRepository.streamStatuses().listen(
        _onStatuses,
        onError: _onLoadError,
      ),
      _taskRepository
          .streamScheduledTasks(this.date)
          .listen(_onDay, onError: _onLoadError),
      _taskRepository
          .streamSubtasks(taskId)
          .listen(_onSubtasks, onError: _onLoadError),
      _taskRepository
          .streamComments(taskId)
          .listen(_onComments, onError: _onLoadError),
      memberRepository.streamMembers().listen(
        _onMembers,
        onError: _ignoreNameError,
      ),
      projectRepository.streamProjects().listen(
        _onProjects,
        onError: _ignoreNameError,
      ),
      projectRepository.streamMemberships().listen(
        _onMemberships,
        onError: _ignoreNameError,
      ),
      _taskRepository.streamTypes().listen(_onTypes, onError: _ignoreNameError),
    ]);
  }

  /// Shown when someone who may only comment tries to change the task.
  static const String _readOnlyMessage =
      'Only the task’s assignees, its creator and admins can change it.';

  final TaskRepository _taskRepository;

  /// The signed-in user, who writes the comments.
  final User user;

  final String taskId;

  /// Day of the occurrence whose status the screen shows and changes.
  final DateTime date;

  final DateTime Function() _now;
  final List<StreamSubscription<Object>> _subscriptions =
      <StreamSubscription<Object>>[];
  ScheduledTask? _scheduled;
  bool _isLoading = true;
  String? _loadError;
  List<TaskStatus> _statuses = <TaskStatus>[];
  List<Subtask> _subtasks = <Subtask>[];
  List<Comment> _comments = <Comment>[];
  Map<String, User> _membersById = <String, User>{};
  List<Project> _projects = <Project>[];
  List<ProjectMembership> _memberships = <ProjectMembership>[];
  List<TaskType> _types = <TaskType>[];

  /// The task, or null while loading or after it was deleted.
  Task? get task => _scheduled?.task;

  /// Whether the task hasn't arrived yet.
  bool get isLoading => _isLoading;

  /// Whether the task is no longer scheduled on [date], for example because
  /// it was deleted or moved to another day while the screen was open.
  bool get isMissing => !_isLoading && _loadError == null && _scheduled == null;

  /// Why the task couldn't be loaded, or null.
  String? get loadError => _loadError;

  List<TaskStatus> get statuses => _statuses;
  List<Subtask> get subtasks => _subtasks;
  List<Comment> get comments => _comments;

  /// Members who can be assigned to the task, sorted by name: everyone on
  /// the team for a task without a project, otherwise the project's members
  /// and admins. Removed members can't take on work.
  List<User> get assignableMembers {
    return _membersById.values.where(_isAssignable).toList()
      ..sort((User a, User b) => a.name.compareTo(b.name));
  }

  /// The task's status on [date], or null until the statuses have loaded.
  TaskStatus? get status {
    final String? statusId = _scheduled?.occurrence.statusId;
    for (final TaskStatus status in _statuses) {
      if (status.id == statusId) {
        return status;
      }
    }
    return null;
  }

  /// Names of the assignees, with a placeholder for members who aren't
  /// loaded yet, so that the count is right from the start.
  List<String> get assigneeNames {
    return <String>[
      for (final String id in task?.assigneeIds ?? const <String>[])
        memberName(id),
    ];
  }

  /// Name of the task's type, "None" when it has none, or "…" until the
  /// types have loaded.
  String get typeName {
    final String? typeId = task?.typeId;
    for (final TaskType type in _types) {
      if (type.id == typeId) {
        return type.name;
      }
    }
    return typeId == null ? 'None' : '…';
  }

  /// Name of the task's project, or "None" for a standalone task.
  String get projectName {
    final String? projectId = task?.projectId;
    for (final Project project in _projects) {
      if (project.id == projectId) {
        return project.name;
      }
    }
    return projectId == null ? 'None' : '…';
  }

  /// Number of checked-off subtasks, shown as "2 of 4".
  int get doneSubtaskCount {
    return _subtasks.where((Subtask subtask) => subtask.isDone).length;
  }

  /// When the task happens, such as "Thursday, 12 March · one-time" or
  /// "Thursday, 12 March · repeats weekly".
  String get scheduleLabel {
    final RecurrenceFrequency? recurrence = task?.recurrence;
    final String day = formatLongDate(date);
    if (recurrence == null) {
      return '$day · one-time';
    }
    return '$day · repeats ${recurrence.name}';
  }

  /// Says where the end-of-day rule moved the task from, such as "Moved
  /// from yesterday · was Medium", or null when it wasn't moved to [date].
  String? get escalationNote {
    final Escalation? escalation = task?.escalation;
    if (escalation == null || escalation.toDate != date) {
      return null;
    }
    return formatEscalationNote(escalation);
  }

  /// The signed-in user with their role from the member list, because
  /// sign-in alone doesn't know whether they're an admin.
  User get _currentMember => _membersById[user.id] ?? user;

  /// Whether the signed-in user may change this task: its status,
  /// assignees, subtasks and details. Everyone may comment.
  bool get canEdit {
    final Task? current = task;
    return current != null && canEditTask(current, _currentMember);
  }

  /// Whether the signed-in user may choose the task's assignees. Only
  /// admins may; a member's own task stays assigned to them.
  bool get canAssign => task != null && _currentMember.isAdmin;

  /// Whether the signed-in user may delete this task.
  bool get canDelete {
    final Task? current = task;
    return current != null && canDeleteTask(current, _currentMember);
  }

  /// Name of the member with [userId], or "Unknown member" when they aren't
  /// loaded, such as while the team is still loading.
  String memberName(String userId) {
    return _membersById[userId]?.name ?? 'Unknown member';
  }

  /// How long ago [comment] was written, such as "5m ago".
  String commentAge(Comment comment) {
    return formatRelativeTime(comment.createdAt, _now());
  }

  /// Moves the task to [newStatus] on [date] only. Returns the error to
  /// show, or null on success.
  Future<String?> changeStatus(TaskStatus newStatus) async {
    if (!canEdit) {
      return _readOnlyMessage;
    }
    return runGuarded(() {
      return _taskRepository.updateOccurrenceStatus(
        taskId: taskId,
        date: date,
        statusId: newStatus.id,
      );
    });
  }

  /// Replaces the assignees by [userIds]. Only admins may. Refuses an empty
  /// list, because every task needs someone responsible (REQ-F01.1).
  /// Returns the error to show, or null on success.
  Future<String?> updateAssignees(List<String> userIds) async {
    if (!canAssign) {
      return 'Only admins can choose who is assigned to a task.';
    }
    if (userIds.isEmpty) {
      return 'Choose at least one member';
    }
    return runGuarded(() {
      return _taskRepository.updateAssignees(taskId: taskId, userIds: userIds);
    });
  }

  /// Checks [subtask] off, or unchecks it when it's done. Returns the error
  /// to show, or null on success.
  Future<String?> toggleSubtask(Subtask subtask) async {
    if (!canEdit) {
      return _readOnlyMessage;
    }
    return runGuarded(() {
      return _taskRepository.updateSubtaskDone(
        subtaskId: subtask.id,
        isDone: !subtask.isDone,
      );
    });
  }

  /// Adds a step titled [title] to the end of the list. Returns the error to
  /// show, or null on success.
  Future<String?> addSubtask(String title) async {
    if (!canEdit) {
      return _readOnlyMessage;
    }
    final String trimmed = title.trim();
    if (trimmed.isEmpty) {
      return 'Enter a name for the step';
    }
    return runGuarded(() {
      return _taskRepository.createSubtask(taskId: taskId, title: trimmed);
    });
  }

  /// Deletes the task with its days, subtasks and comments. Returns the
  /// error to show, or null on success.
  Future<String?> deleteTask() async {
    if (!canDelete) {
      return 'Only admins and the task’s creator can delete it.';
    }
    return runGuarded(() => _taskRepository.deleteTask(taskId));
  }

  /// Posts [text] as a comment by [user]. Returns the error to show, or null
  /// on success.
  Future<String?> addComment(String text) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      return 'Write a comment first';
    }
    return runGuarded(() {
      return _taskRepository.createComment(taskId: taskId, text: trimmed);
    });
  }

  @override
  void dispose() {
    for (final StreamSubscription<Object> subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  /// Picks this task out of the day's tasks; null means it's gone.
  void _onDay(List<ScheduledTask> day) {
    _scheduled = null;
    for (final ScheduledTask scheduled in day) {
      if (scheduled.task.id == taskId) {
        _scheduled = scheduled;
      }
    }
    _isLoading = false;
    notifyListeners();
  }

  void _onStatuses(List<TaskStatus> statuses) {
    _statuses = statuses;
    notifyListeners();
  }

  void _onSubtasks(List<Subtask> subtasks) {
    _subtasks = subtasks;
    notifyListeners();
  }

  void _onComments(List<Comment> comments) {
    _comments = comments;
    notifyListeners();
  }

  void _onMembers(List<User> members) {
    _membersById = <String, User>{
      for (final User member in members) member.id: member,
    };
    notifyListeners();
  }

  void _onProjects(List<Project> projects) {
    _projects = projects;
    notifyListeners();
  }

  void _onMemberships(List<ProjectMembership> memberships) {
    _memberships = memberships;
    notifyListeners();
  }

  /// Whether [member] is still on the team and may work on the task: any
  /// member when it has no project, otherwise only the project's members
  /// and admins, as the database requires.
  bool _isAssignable(User member) {
    if (!member.isActive) {
      return false;
    }
    final String? projectId = task?.projectId;
    if (projectId == null || member.isAdmin) {
      return true;
    }
    return _memberships.any((ProjectMembership m) {
      return m.projectId == projectId && m.userId == member.id;
    });
  }

  void _onTypes(List<TaskType> types) {
    _types = types;
    notifyListeners();
  }

  /// Keeps showing "Unknown member" and "…" when names can't be loaded; the
  /// task itself reports connection problems.
  static void _ignoreNameError(Object error) {}

  /// Shows the message of a `RepositoryException`, or a generic one for other
  /// errors, so that internals aren't shown to the user.
  void _onLoadError(Object error) {
    _isLoading = false;
    _loadError = error is RepositoryException
        ? error.message
        : 'The task could not be loaded. Please try again.';
    notifyListeners();
  }
}
