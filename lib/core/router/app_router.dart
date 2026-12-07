import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/controllers/auth_controller.dart';
import 'package:cinelog/features/auth/presentation/login_screen.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/presentation/register_screen.dart';
import 'package:cinelog/features/auth/presentation/splash_screen.dart';
import 'package:cinelog/features/movies/presentation/screens/home_screen.dart';
import 'package:cinelog/features/movies/presentation/screens/movie_details_screen.dart';
import 'package:cinelog/features/movies/presentation/screens/search_screen.dart';
import 'package:cinelog/features/watchlist/presentation/screens/watchlist_screen.dart';
import 'package:cinelog/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Notifies the router when the auth state changes so GoRouter re-runs its
/// redirect without rebuilding a new GoRouter instance.
final _authChangeNotifierProvider = Provider<_AuthChangeNotifier>((ref) {
  final notifier = _AuthChangeNotifier();
  ref.onDispose(notifier.dispose);
  return notifier;
});

class _AuthChangeNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Provides the shared [GoRouter] for CineLog.
final goRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.read(_authChangeNotifierProvider);
  ref.listen(authStateProvider, (previous, next) => notifier.notify());

  return GoRouter(
    refreshListenable: notifier,
    redirect: (context, state) =>
        redirectFor(ref.read(authStateProvider), state.uri.path),
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) =>
            redirectFor(ref.read(authStateProvider), state.uri.path),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _TabShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/watchlist',
                builder: (context, state) => const WatchlistScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/movie/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const NotFoundScreen(message: 'Movie not found');
          }
          return MovieDetailsScreen(movieId: id);
        },
      ),
      GoRoute(
        path: '/movie/:id/review',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const NotFoundScreen();
          }
          return PlaceholderScreen('Review Movie $id');
        },
      ),
      GoRoute(
        path: '/movie/:id/reviews',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const NotFoundScreen();
          }
          return PlaceholderScreen('Reviews Movie $id');
        },
      ),
      GoRoute(
        path: '/profile/reviews',
        builder: (context, state) => const PlaceholderScreen('Profile Reviews'),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const PlaceholderScreen('Edit Profile'),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const PlaceholderScreen('Settings'),
      ),
    ],
  );
});

/// Pure redirect rule: auth state + location in, redirect or null out.
String? redirectFor(AsyncValue<AppUser?> auth, String location) {
  if (auth.isLoading) {
    return location == '/splash' ? null : '/splash';
  }

  final signedIn = auth.value != null;

  if (!signedIn) {
    if (location == '/login' || location == '/register') {
      return null;
    }
    return '/login';
  }

  // Signed in: leave auth/root routes so an authenticated user never lands on
  // a public entry screen.
  if (location == '/' ||
      location == '/splash' ||
      location == '/login' ||
      location == '/register') {
    return '/home';
  }

  return null;
}

class _TabShell extends StatelessWidget {
  const _TabShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.list), label: 'Watchlist'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

/// A temporary placeholder screen that shows its route name.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Center(child: Text('$name screen')),
    );
  }
}

/// Real profile screen: shows the signed-in user and a sign-out button.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final user = auth.value;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () {
              ref.read(themeModeProvider.notifier).setThemeMode(
                    isDark ? ThemeMode.light : ThemeMode.dark,
                  );
            },
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (user != null) ...[
              Text('Signed in as ${user.displayName}'),
              const SizedBox(height: 8),
              Text(
                user.email,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 24),
            ],
            FilledButton(
              onPressed: auth.isLoading ? null : () => _onSignOut(ref),
              child: const Text('Sign out'),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                _PushButton('Movie 123', '/movie/123'),
                _PushButton('Review 123', '/movie/123/review'),
                _PushButton('Reviews 123', '/movie/123/reviews'),
                _PushButton('Profile Reviews', '/profile/reviews'),
                _PushButton('Edit Profile', '/profile/edit'),
                _PushButton('Settings', '/settings'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onSignOut(WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).signOut();
  }
}

class _PushButton extends StatelessWidget {
  const _PushButton(this.label, this.route);
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: () => context.push(route),
      child: Text(label),
    );
  }
}

/// Not found screen with a back action.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, this.message = 'Not found'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.pop(),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
