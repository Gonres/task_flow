import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'config/auth_redirect_url.dart';
import 'config/supabase_publishable_key.dart';
import 'config/supabase_url.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/fake_auth_repository.dart';
import 'data/repositories/fake_member_repository.dart';
import 'data/repositories/fake_task_repository.dart';
import 'data/repositories/member_repository.dart';
import 'data/repositories/supabase_auth_repository.dart';
import 'data/repositories/supabase_member_repository.dart';
import 'data/repositories/supabase_task_repository.dart';
import 'data/repositories/task_repository.dart';
import 'task_flow_app.dart';

/// Locks the app to portrait, because it's designed for phones only, and
/// starts it with the Supabase backend.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  final (AuthRepository auth, TaskRepository tasks, MemberRepository members) =
      await _createRepositories();
  runApp(
    TaskFlowApp(
      authRepository: auth,
      taskRepository: tasks,
      memberRepository: members,
    ),
  );
}

/// Connects to Supabase and returns its repositories. Falls back to the fake
/// backend when no Supabase keys were passed at build time, so that the app
/// still runs without a project.
Future<(AuthRepository, TaskRepository, MemberRepository)>
_createRepositories() async {
  if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
    debugPrint(
      'Supabase keys missing, using fake repositories. '
      'Run with --dart-define-from-file=supabase.json to connect.',
    );
    return (FakeAuthRepository(), FakeTaskRepository(), FakeMemberRepository());
  }
  final Supabase supabase = await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
  return (
    SupabaseAuthRepository(
      auth: supabase.client.auth,
      redirectUrl: authRedirectUrl,
    ),
    SupabaseTaskRepository(client: supabase.client),
    SupabaseMemberRepository(client: supabase.client),
  );
}
