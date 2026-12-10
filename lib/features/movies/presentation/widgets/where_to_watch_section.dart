import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/core/constants.dart';
import 'package:cinelog/features/movies/domain/movie_watch_providers.dart';
import 'package:cinelog/features/movies/presentation/providers/movie_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shows TMDB watch providers for a movie in the configured region.
class WhereToWatchSection extends ConsumerWidget {
  /// Creates a [WhereToWatchSection].
  const WhereToWatchSection({super.key, required this.movieId});

  /// TMDB movie id.
  final int movieId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(watchProvidersProvider(movieId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Where to watch', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (_, __) => Text(
            'Could not load watch providers.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.hintColor,
            ),
          ),
          data: (country) {
            if (country == null || !country.hasAnyProvider) {
              return Text(
                'Not available to stream in your region yet.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.hintColor,
                ),
              );
            }

            final link = country.link?.trim();
            final hasLink = link != null && link.isNotEmpty;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProviderGroups(country: country),
                if (hasLink) ...[
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: () => _openLink(context, link),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open on JustWatch'),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Data provided by JustWatch',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _openLink(BuildContext context, String link) async {
    try {
      final uri = Uri.parse(link);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't open the link.")),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't open the link.")),
        );
      }
    }
  }
}

class _ProviderGroups extends StatelessWidget {
  const _ProviderGroups({required this.country});

  final WatchProviderCountry country;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (country.flatrate.isNotEmpty)
          _ProviderGroup(label: 'Stream', providers: country.flatrate),
        if (country.rent.isNotEmpty)
          _ProviderGroup(label: 'Rent', providers: country.rent),
        if (country.buy.isNotEmpty)
          _ProviderGroup(label: 'Buy', providers: country.buy),
      ],
    );
  }
}

class _ProviderGroup extends StatelessWidget {
  const _ProviderGroup({required this.label, required this.providers});

  final String label;
  final List<WatchProvider> providers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final provider in providers)
                _ProviderTile(provider: provider),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({required this.provider});

  final WatchProvider provider;

  static const String _logoSize = 'w92';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logoPath = provider.logoPath;
    final logoUrl = (logoPath == null || logoPath.isEmpty)
        ? null
        : '${Constants.tmdbImageBaseUrl}$_logoSize$logoPath';

    return SizedBox(
      width: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 48,
              height: 48,
              child: logoUrl == null
                  ? _LogoFallback(name: provider.providerName)
                  : CachedNetworkImage(
                      imageUrl: logoUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          _LogoFallback(name: provider.providerName),
                      errorWidget: (_, __, ___) =>
                          _LogoFallback(name: provider.providerName),
                    ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            provider.providerName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LogoFallback extends StatelessWidget {
  const _LogoFallback({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}
