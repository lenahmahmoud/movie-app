import 'package:cinelog/core/config/env.dart';
import 'package:cinelog/core/router/app_router.dart';
import 'package:cinelog/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the TMDB read token (injected via dart-define) so it can be
/// overridden in tests without editing [tmdbReadToken].
final tmdbReadTokenProvider = Provider<String>((_) => tmdbReadToken);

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

/// Theme mode notifier, defaulting to system. Persisted in Phase 7.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) => state = mode;
}

/// Provides the [ThemeMode] for the app.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Screen shown when the TMDB read token is missing.
class MissingTokenScreen extends StatelessWidget {
  const MissingTokenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mutedStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).hintColor);
    return Scaffold(
      appBar: AppBar(title: const Text('CineLog')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Missing TMDB token',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Run the app with your TMDB read token:',
                textAlign: TextAlign.center,
                style: mutedStyle,
              ),
              const SizedBox(height: 8),
              Text(
                'flutter run --dart-define-from-file=env.json',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontFamily: 'monospace'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Text(
                'Copy env.example.json to env.json and add your TMDB_READ_TOKEN.',
                textAlign: TextAlign.center,
                style: mutedStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
