// App entry point: initializes Firebase, loads the saved theme, and starts the app.
// It also shows the missing-token screen when the TMDB token is not configured.

import 'package:cinelog/firebase_options.dart';
import 'package:cinelog/screens/auth_gate.dart';
import 'package:cinelog/theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TMDB read access token, injected at build time via:
///   flutter run --dart-define-from-file=env.json
const String tmdbReadToken = String.fromEnvironment('TMDB_READ_TOKEN');

/// Global theme mode notifier. The whole app listens to this.
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(
  ThemeMode.system,
);

/// SharedPreferences key used to save the theme mode.
const String kThemeModeKey = 'theme_mode';

/// Global navigator key so we can clear pushed screens on sign out / delete.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Load the saved theme before showing the app so it starts with the right mode.
  final prefs = await SharedPreferences.getInstance();
  themeModeNotifier.value = _loadThemeMode(prefs);

  runApp(const CineLogApp());
}

// Reads the saved theme mode from SharedPreferences.
ThemeMode _loadThemeMode(SharedPreferences prefs) {
  final value = prefs.getString(kThemeModeKey);
  switch (value) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    case 'system':
    default:
      return ThemeMode.system;
  }
}

/// Saves the theme mode to SharedPreferences.
Future<void> saveThemeMode(ThemeMode mode) async {
  final prefs = await SharedPreferences.getInstance();
  final value = switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };
  await prefs.setString(kThemeModeKey, value);
}

/// Root widget of the CineLog app.
class CineLogApp extends StatelessWidget {
  const CineLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuild MaterialApp when the theme mode changes.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        if (tmdbReadToken.isEmpty) {
          return MaterialApp(
            title: 'CineLog',
            theme: lightTheme(),
            darkTheme: darkTheme(),
            themeMode: mode,
            home: const MissingTokenScreen(),
          );
        }

        return MaterialApp(
          navigatorKey: navigatorKey,
          title: 'CineLog',
          theme: lightTheme(),
          darkTheme: darkTheme(),
          themeMode: mode,
          home: const AuthGate(),
        );
      },
    );
  }
}

/// Screen shown when the TMDB read token is not configured.
class MissingTokenScreen extends StatelessWidget {
  const MissingTokenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CineLog')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 56),
              const SizedBox(height: 16),
              Text(
                'Missing TMDB token',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'flutter run --dart-define-from-file=env.json',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
