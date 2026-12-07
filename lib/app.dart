import 'package:cinelog/core/config/env.dart';
import 'package:flutter/material.dart';

/// Root widget of the CineLog app.
///
/// When the TMDB read token is missing (not injected via
/// `--dart-define-from-file=env.json`), shows a screen explaining how to run
/// the app instead of the real UI.
class CineLogApp extends StatelessWidget {
  const CineLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CineLog',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: tmdbReadToken.isEmpty
          ? const MissingTokenScreen()
          : const CineLogHome(),
    );
  }
}

class MissingTokenScreen extends StatelessWidget {
  const MissingTokenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CineLog'),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Missing TMDB token',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text(
              'Run the app with your TMDB read token:',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'flutter run --dart-define-from-file=env.json',
              style: TextStyle(fontFamily: 'monospace'),
            ),
            SizedBox(height: 24),
            Text(
              'Copy env.example.json to env.json and add your TMDB_READ_TOKEN.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class CineLogHome extends StatelessWidget {
  const CineLogHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CineLog'),
      ),
      body: const Center(
        child: Text('CineLog'),
      ),
    );
  }
}
