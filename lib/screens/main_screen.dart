// Main screen with the bottom navigation bar and 4 tabs.
// Uses IndexedStack so each tab keeps its state when switching.

import 'package:cinelog/screens/home_screen.dart';
import 'package:cinelog/screens/profile_screen.dart';
import 'package:cinelog/screens/search_screen.dart';
import 'package:cinelog/screens/watchlist_screen.dart';
import 'package:material_ui/material_ui.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // The 4 tab pages. Kept in a list so IndexedStack preserves their state.
  final List<Widget> _pages = const [
    HomeScreen(),
    SearchScreen(),
    WatchlistScreen(),
    ProfileScreen(),
  ];

  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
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


/// Helper to switch the bottom tab from child screens.
class MainScreenTabSwitcher {
  static void goTo(BuildContext context, int index) {
    final state = context.findAncestorStateOfType<_MainScreenState>();
    state?._onDestinationSelected(index);
  }
}
