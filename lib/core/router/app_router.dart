import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:cinelog/features/auth/presentation/login_screen.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/presentation/register_screen.dart';
import 'package:cinelog/features/auth/presentation/splash_screen.dart';
import 'package:cinelog/features/movies/presentation/screens/home_screen.dart';
import 'package:cinelog/features/movies/presentation/screens/movie_details_screen.dart';
import 'package:cinelog/features/movies/presentation/screens/search_screen.dart';
import 'package:cinelog/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:cinelog/features/profile/presentation/screens/profile_screen.dart';
import 'package:cinelog/features/reviews/presentation/screens/movie_reviews_screen.dart';
import 'package:cinelog/features/reviews/presentation/screens/my_reviews_screen.dart';
import 'package:cinelog/features/reviews/presentation/screens/write_review_screen.dart';
import 'package:cinelog/features/settings/presentation/screens/settings_screen.dart';
import 'package:cinelog/features/watchlist/presentation/screens/watchlist_screen.dart';
import 'package:material_ui/material_ui.dart';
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
            return const NotFoundScreen(message: 'Movie not found');
          }
          return WriteReviewScreen(movieId: id);
        },
      ),
      GoRoute(
        path: '/movie/:id/reviews',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const NotFoundScreen(message: 'Movie not found');
          }
          return MovieReviewsScreen(movieId: id);
        },
      ),
      GoRoute(
        path: '/profile/reviews',
        builder: (context, state) => const MyReviewsScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});

/// Pure redirect rule: auth state + location in, redirect or null out.
String? redirectFor(AsyncValue<AppUser?> auth, String location) {
  if (auth.isLoading) {
    // Avoid bouncing an already-authenticated user during transient provider reloads.
    if (auth.hasValue) return null;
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
