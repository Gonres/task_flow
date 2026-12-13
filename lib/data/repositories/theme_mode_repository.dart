import 'package:material_ui/material_ui.dart';

/// Contract for remembering on this device whether the app looks light,
/// dark, or follows the device.
abstract class ThemeModeRepository {
  /// Returns the stored choice, or null when the user never chose one.
  Future<ThemeMode?> getThemeMode();

  /// Stores [themeMode] as the user's choice.
  Future<void> updateThemeMode(ThemeMode themeMode);
}
