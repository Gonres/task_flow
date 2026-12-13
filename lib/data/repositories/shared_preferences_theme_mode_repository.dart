import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme_mode_repository.dart';

/// Keeps the light or dark choice in the device's shared preferences, so
/// that it survives restarts without needing an account.
class SharedPreferencesThemeModeRepository implements ThemeModeRepository {
  new({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const String _key = 'themeMode';

  final SharedPreferencesAsync _preferences;

  /// Returns null also for a value this version doesn't know, so that an
  /// unexpected entry falls back to following the device.
  @override
  Future<ThemeMode?> getThemeMode() async {
    final String? name = await _preferences.getString(_key);
    for (final ThemeMode themeMode in ThemeMode.values) {
      if (themeMode.name == name) {
        return themeMode;
      }
    }
    return null;
  }

  @override
  Future<void> updateThemeMode(ThemeMode themeMode) {
    return _preferences.setString(_key, themeMode.name);
  }
}
