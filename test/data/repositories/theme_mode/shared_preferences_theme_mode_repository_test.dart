import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:task_flow/data/repositories/theme_mode/shared_preferences_theme_mode_repository.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('has no choice until one is stored', () async {
    final SharedPreferencesThemeModeRepository repository =
        SharedPreferencesThemeModeRepository.instance;

    expect(await repository.getThemeMode(), isNull);

    await repository.updateThemeMode(ThemeMode.dark);

    expect(await repository.getThemeMode(), ThemeMode.dark);
  });

  test('is the same object everywhere', () {
    expect(
      SharedPreferencesThemeModeRepository.instance,
      same(SharedPreferencesThemeModeRepository.instance),
    );
  });
}
