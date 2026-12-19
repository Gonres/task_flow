import 'package:material_ui/material_ui.dart';

import '../../config/supabase_publishable_key.dart';
import '../../config/supabase_url.dart';
import '../repositories/auth/auth_repository.dart';
import '../repositories/member/member_repository.dart';
import '../repositories/project/project_repository.dart';
import '../repositories/task/task_repository.dart';
import 'fake_repository_factory.dart';
import 'supabase_repository_factory.dart';

/// Creates the app's repositories, all backed by the same backend, so that
/// the rest of the app never names a concrete repository class and never
/// mixes repositories of different backends.
abstract interface class RepositoryFactory {
  /// Returns the Supabase factory when its keys were passed at build time,
  /// otherwise the fake one, so that the app still runs without a project.
  factory fromConfig() {
    if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
      debugPrint(
        'Supabase keys missing, using fake repositories. '
        'Run with --dart-define-from-file=supabase.json to connect.',
      );
      return FakeRepositoryFactory();
    }
    return SupabaseRepositoryFactory(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
  }

  /// Prepares the backend. Must complete before any repository is created.
  Future<void> connect();

  AuthRepository createAuthRepository();

  TaskRepository createTaskRepository();

  MemberRepository createMemberRepository();

  ProjectRepository createProjectRepository();
}
