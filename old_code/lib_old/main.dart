import 'package:cinelog/app.dart';
import 'package:cinelog/features/settings/data/settings_repository_impl.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  final settingsRepository = SettingsRepositoryImpl(prefs);
  final initialThemeMode = settingsRepository.loadThemeMode();
  runApp(
    ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        initialThemeModeProvider.overrideWithValue(initialThemeMode),
      ],
      child: const CineLogApp(),
    ),
  );
}
