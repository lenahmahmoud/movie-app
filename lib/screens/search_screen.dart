// Search screen placeholder for Stage 1.
// Will show TMDB search in Stage 2.

import 'package:material_ui/material_ui.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: const Center(child: Text('Search coming in Stage 2')),
    );
  }
}
