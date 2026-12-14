import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'config/auth_redirect_url.dart';
import 'config/supabase_publishable_key.dart';
import 'config/supabase_url.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/fake_auth_repository.dart';
import 'data/repositories/fake_member_repository.dart';
import 'data/repositories/fake_project_repository.dart';
import 'data/repositories/fake_task_repository.dart';
import 'data/repositories/member_repository.dart';
import 'data/repositories/project_repository.dart';
import 'data/repositories/shared_preferences_theme_mode_repository.dart';
import 'data/repositories/supabase_auth_repository.dart';
import 'data/repositories/supabase_member_repository.dart';
import 'data/repositories/supabase_project_repository.dart';
import 'data/repositories/supabase_task_repository.dart';
import 'data/repositories/task_repository.dart';
import 'data/repositories/theme_mode_repository.dart';
import 'domain/models/user.dart';
import 'task_flow_app.dart';

/// Locks the app to portrait, because it's designed for phones only, loads
/// the remembered light or dark choice and the signed-in user, and starts
/// the app with the Supabase backend.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  final _Repositories repositories = await _createRepositories();
  final ThemeModeRepository themeModes = SharedPreferencesThemeModeRepository();
  final ThemeMode? themeMode = await themeModes.getThemeMode();
  final User? user = await repositories.auth.getCurrentUser();
  runApp(
    TaskFlowApp(
      initialUser: user,
      authRepository: repositories.auth,
      taskRepository: repositories.tasks,
      memberRepository: repositories.members,
      projectRepository: repositories.projects,
      themeModeRepository: themeModes,
      initialThemeMode: themeMode ?? ThemeMode.system,
    ),
  );
}

/// Connects to Supabase and returns its repositories. Falls back to the fake
/// backend when no Supabase keys were passed at build time, so that the app
/// still runs without a project.
Future<_Repositories> _createRepositories() async {
  if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
    debugPrint(
      'Supabase keys missing, using fake repositories. '
      'Run with --dart-define-from-file=supabase.json to connect.',
    );
    return (
      auth: FakeAuthRepository(),
      tasks: FakeTaskRepository(),
      members: FakeMemberRepository(),
      projects: FakeProjectRepository(),
    );
  }
  final Supabase supabase = await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
  return (
    auth: SupabaseAuthRepository(
      client: supabase.client,
      redirectUrl: authRedirectUrl,
    ),
    tasks: SupabaseTaskRepository(client: supabase.client),
    members: SupabaseMemberRepository(client: supabase.client),
    projects: SupabaseProjectRepository(client: supabase.client),
  );
}

/// The app's repositories, all backed by the same backend.
typedef _Repositories = ({
  AuthRepository auth,
  TaskRepository tasks,
  MemberRepository members,
  ProjectRepository projects,
});
