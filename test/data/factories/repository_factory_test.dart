import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/data/factories/fake_repository_factory.dart';
import 'package:task_flow/data/factories/repository_factory.dart';
import 'package:task_flow/data/repositories/auth/fake_auth_repository.dart';
import 'package:task_flow/data/repositories/member/fake_member_repository.dart';
import 'package:task_flow/data/repositories/project/fake_project_repository.dart';
import 'package:task_flow/data/repositories/task/fake_task_repository.dart';

void main() {
  test('falls back to fake repositories without Supabase keys', () async {
    final RepositoryFactory repositories = RepositoryFactory.fromConfig();
    await repositories.connect();

    expect(repositories, isA<FakeRepositoryFactory>());
    expect(repositories.createAuthRepository(), isA<FakeAuthRepository>());
    expect(repositories.createTaskRepository(), isA<FakeTaskRepository>());
    expect(repositories.createMemberRepository(), isA<FakeMemberRepository>());
    expect(
      repositories.createProjectRepository(),
      isA<FakeProjectRepository>(),
    );
  });
}
