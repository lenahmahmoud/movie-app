import 'package:material_ui/material_ui.dart';

/// Contract for local settings persistence.
abstract class SettingsRepository {
  /// Loads the saved theme mode.
  ThemeMode loadThemeMode();

  /// Persists the selected theme mode.
  Future<void> saveThemeMode(ThemeMode mode);
}
