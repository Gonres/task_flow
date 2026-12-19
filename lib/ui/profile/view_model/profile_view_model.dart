import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth/auth_exception.dart';
import '../../../data/repositories/auth/auth_repository.dart';
import '../../../data/repositories/member/member_repository.dart';
import '../../../data/repositories/task/task_repository.dart';
import '../../../domain/models/scheduled_task.dart';
import '../../../domain/models/task_status.dart';
import '../../../domain/models/user.dart';
import '../../../domain/models/workload.dart';
import '../../../domain/services/date_only.dart';
import '../../../domain/services/workload_by_member.dart';
import '../../core/format/format_workload.dart';

/// Holds the profile's state: who is signed in, with the role from the
/// member list, their open work for the coming seven days, and signing out.
class ProfileViewModel extends ChangeNotifier {
  /// Starts with [user] as returned by sign-in and loads the member list,
  /// the statuses, and the tasks of the seven days from [today], which
  /// defaults to the current date and can be fixed in tests.
  new({
    required this._authRepository,
    required MemberRepository memberRepository,
    required TaskRepository taskRepository,
    required this.user,
    DateTime? today,
  }) {
    final DateTime first = dateOnly(today ?? DateTime.now());
    _subscriptions.addAll(<StreamSubscription<Object>>[
      memberRepository.streamMembers().listen(
        _onMembers,
        onError: _ignoreError,
      ),
      taskRepository.streamStatuses().listen(
        _onStatuses,
        onError: _ignoreError,
      ),
      taskRepository
          .streamScheduledTasksBetween(
            first: first,
            last: DateTime(first.year, first.month, first.day + 6),
          )
          .listen(_onWeek, onError: _ignoreError),
    ]);
  }

  final AuthRepository _authRepository;

  /// The signed-in user as returned by sign-in, whose role is unknown.
  final User user;

  final List<StreamSubscription<Object>> _subscriptions =
      <StreamSubscription<Object>>[];
  User? _member;
  List<TaskStatus> _statuses = <TaskStatus>[];
  List<ScheduledTask> _week = <ScheduledTask>[];
  bool _isSigningOut = false;

  /// The signed-in user's name, from the member list once it has loaded.
  String get name => _member?.name ?? user.name;

  String get email => _member?.email ?? user.email;

  /// The user's role, or an empty string until the member list has loaded,
  /// because sign-in alone doesn't know it.
  String get roleLabel => _member?.role.label ?? '';

  /// Line under the name: the email, followed by the role once it's known.
  String get subtitle {
    final String role = roleLabel;
    return role.isEmpty ? email : '$email · $role';
  }

  /// The user's open work in the coming seven days, such as "3 open tasks ·
  /// 4h 30m this week".
  String get workloadLabel {
    final Set<String> doneIds = <String>{
      for (final TaskStatus status in _statuses)
        if (status.isDone) status.id,
    };
    final Workload workload =
        workloadByMember(_week, doneIds)[user.id] ?? const Workload();
    return formatWorkload(workload);
  }

  /// Whether signing out is in progress.
  bool get isSigningOut => _isSigningOut;

  /// Ends the session. Returns the error to show, or null on success.
  /// Returns null without doing anything while already signing out.
  Future<String?> signOut() async {
    if (_isSigningOut) {
      return null;
    }
    _isSigningOut = true;
    notifyListeners();
    try {
      await _authRepository.signOut();
      return null;
    } on AuthException catch (exception) {
      return exception.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _isSigningOut = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final StreamSubscription<Object> subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  /// Picks the signed-in user out of the team.
  void _onMembers(List<User> members) {
    for (final User member in members) {
      if (member.id == user.id) {
        _member = member;
      }
    }
    notifyListeners();
  }

  void _onStatuses(List<TaskStatus> statuses) {
    _statuses = statuses;
    notifyListeners();
  }

  void _onWeek(List<ScheduledTask> week) {
    _week = week;
    notifyListeners();
  }

  /// Keeps showing what sign-in knows when the team can't be loaded; the
  /// other tabs report connection problems.
  static void _ignoreError(Object error) {}
}
