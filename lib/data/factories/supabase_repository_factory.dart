import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, SupabaseClient;

import '../../config/auth_redirect_url.dart';
import '../dao/comment/supabase_comment_dao.dart';
import '../dao/member/supabase_member_dao.dart';
import '../dao/project/supabase_project_dao.dart';
import '../dao/project_membership/supabase_project_membership_dao.dart';
import '../dao/subtask/supabase_subtask_dao.dart';
import '../dao/task/supabase_task_dao.dart';
import '../dao/task_occurrence/supabase_task_occurrence_dao.dart';
import '../dao/task_status/supabase_task_status_dao.dart';
import '../dao/task_type/supabase_task_type_dao.dart';
import '../repositories/auth/auth_repository.dart';
import '../repositories/auth/supabase_auth_repository.dart';
import '../repositories/member/member_repository.dart';
import '../repositories/project/project_repository.dart';
import '../repositories/task/task_repository.dart';
import 'repository_factory.dart';

/// Creates repositories that share one connection to the Supabase project
/// at [_url].
class SupabaseRepositoryFactory implements RepositoryFactory {
  new({required this._url, required this._publishableKey});

  final String _url;
  final String _publishableKey;

  /// The connection shared by all repositories, set by [connect].
  late final SupabaseClient _client;

  /// Initializes Supabase, which also restores the session of a user who
  /// signed in during an earlier start.
  @override
  Future<void> connect() async {
    final Supabase supabase = await Supabase.initialize(
      url: _url,
      publishableKey: _publishableKey,
    );
    _client = supabase.client;
  }

  @override
  AuthRepository createAuthRepository() {
    return SupabaseAuthRepository(
      client: _client,
      redirectUrl: authRedirectUrl,
    );
  }

  @override
  TaskRepository createTaskRepository() {
    return TaskRepository(
      statuses: SupabaseTaskStatusDao(client: _client),
      types: SupabaseTaskTypeDao(client: _client),
      tasks: SupabaseTaskDao(client: _client),
      occurrences: SupabaseTaskOccurrenceDao(client: _client),
      subtasks: SupabaseSubtaskDao(client: _client),
      comments: SupabaseCommentDao(client: _client),
    );
  }

  @override
  MemberRepository createMemberRepository() {
    return MemberRepository(dao: SupabaseMemberDao(client: _client));
  }

  @override
  ProjectRepository createProjectRepository() {
    return ProjectRepository(
      dao: SupabaseProjectDao(client: _client),
      memberships: SupabaseProjectMembershipDao(client: _client),
    );
  }
}
