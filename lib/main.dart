// App entry point: initializes Firebase and starts the app.
// It also shows the missing-token screen when the TMDB token is not configured.

import 'package:cinelog/firebase_options.dart';
import 'package:cinelog/screens/auth_gate.dart';
import 'package:cinelog/theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

/// TMDB read access token provided at build/run time.
const String tmdbReadToken = String.fromEnvironment('TMDB_READ_TOKEN');

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Initialize Flutter, Firebase, then run the app.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const CineLogApp());
}

/// Root widget of the CineLog app.
class CineLogApp extends StatelessWidget {
  const CineLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (tmdbReadToken.isEmpty) {
      return MaterialApp(
        title: 'CineLog',
        theme: darkTheme(),
        home: const MissingTokenScreen(),
      );
    }

    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'CineLog',
      theme: darkTheme(),
      home: const AuthGate(),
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
