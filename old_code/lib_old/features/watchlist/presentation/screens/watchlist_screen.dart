import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/theme/app_theme.dart';
import 'package:cinelog/core/widgets/empty_view.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/core/widgets/poster_image.dart';
import 'package:cinelog/features/watchlist/domain/watchlist_item.dart';
import 'package:cinelog/features/watchlist/presentation/providers/watchlist_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Screen showing the current user's watchlist.
class WatchlistScreen extends ConsumerWidget {
  /// Creates a [WatchlistScreen].
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchlistAsync = ref.watch(watchlistProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Watchlist'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: watchlistAsync.when(
              loading: () =>
                  const _WatchlistTabs(plannedCount: 0, watchedCount: 0),
              error: (_, _) =>
                  const _WatchlistTabs(plannedCount: 0, watchedCount: 0),
              data: (items) {
                final planned = items
                    .where((i) => i.status == WatchStatus.planned)
                    .length;
                final watched = items
                    .where((i) => i.status == WatchStatus.watched)
                    .length;
                return _WatchlistTabs(
                  plannedCount: planned,
                  watchedCount: watched,
                );
              },
            ),
          ),
        ),
        body: watchlistAsync.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            message: error is AppException
                ? error.message
                : 'Something went wrong.',
            onRetry: () => ref.invalidate(watchlistProvider),
          ),
          data: (items) {
            final planned = items
                .where((i) => i.status == WatchStatus.planned)
                .toList();
            final watched = items
                .where((i) => i.status == WatchStatus.watched)
                .toList()
              ..sort((a, b) {
                final aTime = a.watchedAt;
                final bTime = b.watchedAt;
                if (aTime == null && bTime == null) return 0;
                if (aTime == null) return 1;
                if (bTime == null) return -1;
                return bTime.compareTo(aTime);
              });
            return TabBarView(
              children: [
                _WatchlistTabList(
                  items: planned,
                  empty: EmptyView(
                    icon: Icons.bookmark_border,
                    title: 'Your watchlist is empty',
                    subtitle:
                        'Discover movies and save the ones you want to watch.',
                    action: FilledButton(
                      onPressed: () => context.go('/search'),
                      child: const Text('Explore movies'),
                    ),
                  ),
                ),
                _WatchlistTabList(
                  items: watched,
                  empty: const EmptyView(
                    icon: Icons.check_circle_outline,
                    title: "You haven't marked any movies as watched yet.",
                    subtitle: 'Movies you mark as watched will appear here.',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({
    required this.plannedCount,
    required this.watchedCount,
  });
  final int plannedCount;
  final int watchedCount;

  @override
  Widget build(BuildContext context) {
    return TabBar(
      indicatorColor: Theme.of(context).colorScheme.primary,
      labelColor: Theme.of(context).colorScheme.primary,
      tabs: [
        Tab(text: 'Want to watch ($plannedCount)'),
        Tab(text: 'Watched ($watchedCount)'),
      ],
    );
  }
}

class _WatchlistTabList extends ConsumerWidget {
  const _WatchlistTabList({required this.items, required this.empty});
  final List<WatchlistItem> items;
  final Widget empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return empty;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return _WatchlistTile(item: item);
      },
    );
  }
}

class _WatchlistTile extends ConsumerWidget {
  const _WatchlistTile({required this.item});
  final WatchlistItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = _yearFromReleaseDate(item.releaseDate);
    final dateFormat = DateFormat.yMMMd();
    final added = item.addedAt == null
        ? null
        : dateFormat.format(item.addedAt!);
    final watchedOn = item.watchedAt == null
        ? null
        : dateFormat.format(item.watchedAt!);

    return Dismissible(
      key: ValueKey('watchlist-${item.movieId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Remove from watchlist?'),
                content: Text('Remove "${item.title}" from your watchlist?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) async {
        final original = item;
        await ref.read(watchlistActionsProvider.notifier).remove(item.movieId);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed "${item.title}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                ref.read(watchlistActionsProvider.notifier).restore(original);
              },
            ),
          ),
        );
      },
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push('/movie/${item.movieId}'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 84,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: PosterImage(path: item.posterPath),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (year != null)
                            Text(
                              year,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context).hintColor,
                                  ),
                            ),
                          if (year != null) const SizedBox(width: 10),
                          const Icon(Icons.star, size: 16, color: kCineLogGold),
                          const SizedBox(width: 4),
                          Text(
                            item.voteAverage.toStringAsFixed(1),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Theme.of(context).hintColor),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (added != null)
                        Text(
                          'Added $added',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Theme.of(context).hintColor),
                        ),
                      if (item.status == WatchStatus.watched &&
                          watchedOn != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Watched on $watchedOn',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _StatusChip(status: item.status),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: Theme.of(context).hintColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final WatchStatus status;

  @override
  Widget build(BuildContext context) {
    final isWatched = status == WatchStatus.watched;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isWatched ? 'Watched' : 'Planned',
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

String? _yearFromReleaseDate(String? date) {
  if (date == null || date.length < 4) return null;
  return date.substring(0, 4);
}
