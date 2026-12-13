import 'package:material_ui/material_ui.dart';

import 'theme_mode_repository.dart';

/// In-memory choice for tests, forgotten when the app closes.
class FakeThemeModeRepository implements ThemeModeRepository {
  new({this._themeMode});

  ThemeMode? _themeMode;

  @override
  Future<ThemeMode?> getThemeMode() async => _themeMode;

  @override
  Future<void> updateThemeMode(ThemeMode themeMode) async {
    _themeMode = themeMode;
  }
}
