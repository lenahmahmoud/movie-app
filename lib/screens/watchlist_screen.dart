// Watchlist screen placeholder for Stage 1.
// Will show the real watchlist in Stage 3.

import 'package:material_ui/material_ui.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Watchlist')),
      body: const Center(child: Text('Watchlist coming in Stage 3')),
    );
  }
}
