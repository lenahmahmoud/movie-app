// Watch provider models for the "Where to watch" section.

import 'package:cinelog/models/movie.dart';

/// Default TMDB watch-providers region. Change this to adjust the region.
const String watchProvidersRegion = 'EG';

class WatchProvider {
  const WatchProvider({
    required this.providerId,
    required this.providerName,
    required this.logoPath,
  });

  final int providerId;
  final String providerName;
  final String? logoPath;

  factory WatchProvider.fromJson(Map<String, dynamic> json) {
    return WatchProvider(
      providerId: parseTmdbInt(json['provider_id']),
      providerName: parseTmdbString(json['provider_name'], fallback: 'Unknown'),
      logoPath: parseTmdbNullableString(json['logo_path']),
    );
  }
}

class WatchProviderCountry {
  const WatchProviderCountry({
    required this.link,
    required this.flatrate,
    required this.rent,
    required this.buy,
  });

  final String? link;
  final List<WatchProvider> flatrate;
  final List<WatchProvider> rent;
  final List<WatchProvider> buy;

  bool get hasAnyProvider =>
      flatrate.isNotEmpty || rent.isNotEmpty || buy.isNotEmpty;

  /// Parses the region entry from a TMDB watch/providers response.
  static WatchProviderCountry? fromTmdbResults(
    Map<String, dynamic> json, {
    required String region,
  }) {
    final results = json['results'];
    if (results is! Map) return null;
    final countryRaw = results[region];
    if (countryRaw is! Map) return null;
    final country = countryRaw is Map<String, dynamic>
        ? countryRaw
        : countryRaw.map((key, value) => MapEntry(key.toString(), value));

    return WatchProviderCountry(
      link: parseTmdbNullableString(country['link']),
      flatrate: _parseProviders(country['flatrate']),
      rent: _parseProviders(country['rent']),
      buy: _parseProviders(country['buy']),
    );
  }

  static List<WatchProvider> _parseProviders(Object? raw) {
    if (raw is! List) return const <WatchProvider>[];
    final providers = <WatchProvider>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        providers.add(WatchProvider.fromJson(item));
      } else if (item is Map) {
        providers.add(
          WatchProvider.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        );
      }
    }
    return providers;
  }
}
