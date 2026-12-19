import '../repositories/auth/auth_repository.dart';
import '../repositories/auth/fake_auth_repository.dart';
import '../repositories/member/fake_member_repository.dart';
import '../repositories/member/member_repository.dart';
import '../repositories/project/fake_project_repository.dart';
import '../repositories/project/project_repository.dart';
import '../repositories/task/fake_task_repository.dart';
import '../repositories/task/task_repository.dart';
import 'repository_factory.dart';

/// Creates in-memory repositories with sample data, for running the app
/// without a Supabase project.
class FakeRepositoryFactory implements RepositoryFactory {
  /// Does nothing, because the fake backend needs no connection.
  @override
  Future<void> connect() async {}

  @override
  AuthRepository createAuthRepository() => FakeAuthRepository();

  @override
  TaskRepository createTaskRepository() => FakeTaskRepository();

  @override
  MemberRepository createMemberRepository() => FakeMemberRepository();

  @override
  ProjectRepository createProjectRepository() => FakeProjectRepository();
}
