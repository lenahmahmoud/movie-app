import 'package:cinelog/features/settings/data/settings_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SettingsRepositoryImpl', () {
    test('loads system by default', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepositoryImpl(prefs);
      expect(repo.loadThemeMode(), ThemeMode.system);
    });

    test('saves and restores theme mode (simulated restart)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepositoryImpl(prefs);

      await repo.saveThemeMode(ThemeMode.dark);

      // Simulated restart: new repository instance reading same prefs.
      final repo2 = SettingsRepositoryImpl(prefs);
      expect(repo2.loadThemeMode(), ThemeMode.dark);

      await repo2.saveThemeMode(ThemeMode.light);
      final repo3 = SettingsRepositoryImpl(prefs);
      expect(repo3.loadThemeMode(), ThemeMode.light);
    });

    test('invalid stored value falls back to system', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'bogus'});
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepositoryImpl(prefs);
      expect(repo.loadThemeMode(), ThemeMode.system);
    });
  });
}
