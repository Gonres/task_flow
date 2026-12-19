import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/repositories/auth/auth_exception.dart';
import 'package:task_flow/data/repositories/auth/fake_auth_repository.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';
import 'package:task_flow/domain/models/priority.dart';
import 'package:task_flow/domain/models/task_draft.dart';
import 'package:task_flow/domain/models/user.dart';
import 'package:task_flow/ui/profile/view_model/profile_view_model.dart';

/// Thursday 12 March 2026.
final DateTime _today = DateTime(2026, 3, 12);

/// The user as sign-in returns them, without the role.
const User _signedIn = User(
  id: 'user-1',
  email: 'aisha@taskflow.app',
  name: 'aisha',
);

/// Auth whose sign-out can't reach the server.
class _OfflineAuth extends FakeAuthRepository {
  new() : super(delay: Duration.zero);

  @override
  Future<void> signOut() async {
    throw const AuthException('Can’t reach the server.');
  }
}

ProfileViewModel _open({FakeAuthRepository? auth, FakeTaskRepository? tasks}) {
  return ProfileViewModel(
    authRepository: auth ?? FakeAuthRepository(delay: Duration.zero),
    memberRepository: FakeMemberRepository(),
    taskRepository: tasks ?? FakeTaskRepository(),
    user: _signedIn,
    today: _today,
  );
}

void main() {
  test('shows the name and role from the member list', () async {
    final ProfileViewModel viewModel = _open();
    expect(viewModel.name, 'aisha');
    expect(viewModel.roleLabel, isEmpty);

    await pumpEventQueue();

    expect(viewModel.name, 'Aisha Khan');
    expect(viewModel.email, 'aisha@taskflow.app');
    expect(viewModel.roleLabel, 'Admin');
    viewModel.dispose();
  });

  test('shows the open work of the coming week', () async {
    final FakeTaskRepository tasks = FakeTaskRepository();
    await tasks.createTask(
      TaskDraft(
        title: 'Demo',
        priority: Priority.high,
        estimatedMinutes: 90,
        assigneeIds: const <String>['user-1'],
        startDate: DateTime(2026, 3, 14),
      ),
    );
    final ProfileViewModel viewModel = _open(tasks: tasks);
    await pumpEventQueue();

    expect(viewModel.workloadLabel, '1 open task · 1h 30m this week');
    viewModel.dispose();
  });

  test('signs out, or says why it could not', () async {
    final ProfileViewModel online = _open();
    expect(await online.signOut(), isNull);
    expect(online.isSigningOut, isFalse);
    online.dispose();

    final ProfileViewModel offline = _open(auth: _OfflineAuth());
    expect(await offline.signOut(), 'Can’t reach the server.');
    offline.dispose();
  });
}
