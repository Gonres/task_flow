import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/factories/repository_factory.dart';
import 'data/repositories/auth/auth_repository.dart';
import 'data/repositories/theme_mode/shared_preferences_theme_mode_repository.dart';
import 'data/repositories/theme_mode/theme_mode_repository.dart';
import 'domain/models/user.dart';
import 'task_flow_app.dart';

/// Locks the app to portrait, because it's designed for phones only, loads
/// the remembered light or dark choice and the signed-in user, and starts
/// the app with the backend chosen by [RepositoryFactory.fromConfig].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  final RepositoryFactory repositories = RepositoryFactory.fromConfig();
  await repositories.connect();
  final AuthRepository auth = repositories.createAuthRepository();
  final ThemeModeRepository themeModes =
      SharedPreferencesThemeModeRepository.instance;
  final ThemeMode? themeMode = await themeModes.getThemeMode();
  final User? user = await auth.getCurrentUser();
  runApp(
    TaskFlowApp(
      initialUser: user,
      authRepository: auth,
      taskRepository: repositories.createTaskRepository(),
      memberRepository: repositories.createMemberRepository(),
      projectRepository: repositories.createProjectRepository(),
      themeModeRepository: themeModes,
      initialThemeMode: themeMode ?? ThemeMode.system,
    ),
  );
}
