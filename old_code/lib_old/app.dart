import 'package:cinelog/core/config/env.dart';
import 'package:cinelog/core/router/app_router.dart';
import 'package:cinelog/core/theme/app_theme.dart';
import 'package:cinelog/features/settings/domain/settings_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the TMDB read token (injected via dart-define) so it can be
/// overridden in tests without editing [tmdbReadToken].
final tmdbReadTokenProvider = Provider<String>((_) => tmdbReadToken);

/// Provides the [SettingsRepository]. Overridden in main with a real instance.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return _MemorySettingsRepository();
});

class _MemorySettingsRepository implements SettingsRepository {
  ThemeMode _mode = ThemeMode.system;
  @override
  ThemeMode loadThemeMode() => _mode;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _mode = mode;
  }
}

/// Initial theme mode loaded before runApp. Overridden in main.
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

/// Theme mode notifier, persisted via [SettingsRepository].
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(initialThemeModeProvider);

  /// Updates and persists the theme mode.
  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(settingsRepositoryProvider).saveThemeMode(mode);
  }
}

/// Provides the [ThemeMode] for the app.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Root widget of the CineLog app.
///
/// When the TMDB read token is missing, shows the missing-token screen.
/// Otherwise builds [MaterialApp.router] with light and dark themes.
class CineLogApp extends ConsumerWidget {
  const CineLogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(tmdbReadTokenProvider);
    if (token.isEmpty) {
      return MaterialApp(
        title: 'CineLog',
        theme: lightTheme(),
        darkTheme: darkTheme(),
        themeMode: ref.watch(themeModeProvider),
        home: const MissingTokenScreen(),
      );
    }

    return MaterialApp.router(
      title: 'CineLog',
      theme: lightTheme(),
      darkTheme: darkTheme(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(goRouterProvider),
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
