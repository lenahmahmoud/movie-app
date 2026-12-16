// Profile screen: shows user info, stats, and links to edit/settings/reviews.

import 'package:cinelog/models/review.dart';
import 'package:cinelog/models/user_profile.dart';
import 'package:cinelog/models/watchlist_item.dart';
import 'package:cinelog/screens/edit_profile_screen.dart';
import 'package:cinelog/screens/my_reviews_screen.dart';
import 'package:cinelog/screens/settings_screen.dart';
import 'package:cinelog/services/profile_service.dart';
import 'package:cinelog/services/review_service.dart';
import 'package:cinelog/services/watchlist_service.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService();
  final WatchlistService _watchlistService = WatchlistService();
  final ReviewService _reviewService = ReviewService();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const ErrorView(message: 'Please sign in.'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: StreamBuilder<UserProfile?>(
        stream: _profileService.watchProfile(user.uid),
        builder: (context, profileSnap) {
          if (profileSnap.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (profileSnap.hasError) {
            return ErrorView(
              message: 'Could not load profile.',
              onRetry: () => setState(() {}),
            );
          }

          final profile = profileSnap.data;
          final displayName = (profile?.displayName.isNotEmpty == true)
              ? profile!.displayName
              : (user.displayName ?? 'User');
          final bio = profile?.bio ?? '';
          final createdAt = profile?.createdAt;
          final memberSince = createdAt == null
              ? null
              : DateFormat.yMMMM().format(createdAt);
          final email = user.email ?? '';

          return StreamBuilder<List<WatchlistItem>>(
            stream: _watchlistService.watchWatchlist(user.uid),
            builder: (context, watchSnap) {
              final watchlist = watchSnap.data ?? const <WatchlistItem>[];
              final watchedCount = watchlist
                  .where((i) => i.status == WatchStatus.watched)
                  .length;
              final plannedCount = watchlist
                  .where((i) => i.status == WatchStatus.planned)
                  .length;

              return StreamBuilder<List<Review>>(
                stream: _reviewService.watchByUser(user.uid),
                builder: (context, reviewsSnap) {
                  final reviewsCount = reviewsSnap.data?.length ?? 0;

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Center(
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: _avatarColor(user.uid),
                          child: Text(
                            _initials(displayName),
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          displayName,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      if (bio.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            bio,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Theme.of(context).hintColor),
                          ),
                        ),
                      ],
                      if (email.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            email,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Theme.of(context).hintColor),
                          ),
                        ),
                      ],
                      if (memberSince != null) ...[
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            'Member since $memberSince',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Theme.of(context).hintColor),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'Watched',
                              value: '$watchedCount',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatCard(
                              label: 'Want to watch',
                              value: '$plannedCount',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatCard(
                              label: 'Reviews',
                              value: '$reviewsCount',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const EditProfileScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit profile'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MyReviewsScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.rate_review_outlined),
                        label: const Text('My reviews'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.settings_outlined),
                        label: const Text('Settings'),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

Color _avatarColor(String seed) {
  const colors = [
    Color(0xFF7C4DFF),
    Color(0xFF26A69A),
    Color(0xFFEF5350),
    Color(0xFF42A5F5),
    Color(0xFFFFA726),
    Color(0xFF66BB6A),
  ];
  final hash = seed.codeUnits.fold<int>(0, (a, b) => a + b);
  return colors[hash % colors.length];
}
