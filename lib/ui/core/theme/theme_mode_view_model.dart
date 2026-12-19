import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/theme_mode/theme_mode_repository.dart';

/// Holds whether the app looks light, dark, or follows the device, chosen on
/// the profile, and remembers the choice on this device.
class ThemeModeViewModel extends ChangeNotifier {
  /// Starts with [initialThemeMode], which the app loads before its first
  /// frame, so that it doesn't flash in the wrong colours.
  new({
    required this._repository,
    ThemeMode initialThemeMode = ThemeMode.system,
  }) : _themeMode = initialThemeMode;

  final ThemeModeRepository _repository;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Applies [themeMode] right away and stores it. A failed save only means
  /// the choice is forgotten after a restart, so it isn't reported.
  void selectThemeMode(ThemeMode themeMode) {
    if (themeMode == _themeMode) {
      return;
    }
    _themeMode = themeMode;
    notifyListeners();
    _repository.updateThemeMode(themeMode).catchError(_ignoreSaveError);
  }

  static void _ignoreSaveError(Object error) {}
}
