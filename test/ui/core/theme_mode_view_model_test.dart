import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:task_flow/data/repositories/theme_mode/fake_theme_mode_repository.dart';
import 'package:task_flow/ui/core/theme/theme_mode_view_model.dart';

void main() {
  test('starts with the loaded choice and remembers a new one', () async {
    final FakeThemeModeRepository repository = FakeThemeModeRepository();
    final ThemeModeViewModel viewModel = ThemeModeViewModel(
      repository: repository,
      initialThemeMode: ThemeMode.light,
    );
    int notifications = 0;
    viewModel.addListener(() => notifications++);

    expect(viewModel.themeMode, ThemeMode.light);

    viewModel.selectThemeMode(ThemeMode.dark);
    viewModel.selectThemeMode(ThemeMode.dark);
    await pumpEventQueue();

    expect(viewModel.themeMode, ThemeMode.dark);
    expect(notifications, 1);
    expect(await repository.getThemeMode(), ThemeMode.dark);
    viewModel.dispose();
  });

  test('follows the device by default', () {
    final ThemeModeViewModel viewModel = ThemeModeViewModel(
      repository: FakeThemeModeRepository(),
    );

    expect(viewModel.themeMode, ThemeMode.system);
    viewModel.dispose();
  });
}
