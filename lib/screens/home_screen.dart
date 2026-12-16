// Home screen placeholder for Stage 1.
// Will show TMDB movie sections in Stage 2.

import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CineLog')),
      body: const Center(child: Text('Home coming in Stage 2')),
    );
  }
}
