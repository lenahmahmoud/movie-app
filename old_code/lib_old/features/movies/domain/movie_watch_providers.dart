import 'package:cinelog/features/movies/domain/movie.dart';

/// Default TMDB watch-providers region. Change this to adjust the region.
const String watchProvidersRegion = 'EG';

/// A single streaming/rental/buy provider from TMDB watch providers.
class WatchProvider {
  /// Creates a [WatchProvider].
  const WatchProvider({
    required this.providerId,
    required this.providerName,
    required this.logoPath,
  });

  /// TMDB provider id.
  final int providerId;

  /// Provider display name.
  final String providerName;

  /// Logo image path, or null when unavailable.
  final String? logoPath;

  /// Creates a [WatchProvider] from a TMDB JSON map.
  factory WatchProvider.fromJson(Map<String, dynamic> json) {
    return WatchProvider(
      providerId: parseTmdbInt(json['provider_id']),
      providerName: parseTmdbString(json['provider_name'], fallback: 'Unknown'),
      logoPath: parseTmdbNullableString(json['logo_path']),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is WatchProvider &&
            runtimeType == other.runtimeType &&
            providerId == other.providerId &&
            providerName == other.providerName &&
            logoPath == other.logoPath;
  }

  @override
  int get hashCode => Object.hash(providerId, providerName, logoPath);
}

/// Watch provider availability for a single country/region.
class WatchProviderCountry {
  /// Creates a [WatchProviderCountry].
  const WatchProviderCountry({
    required this.link,
    required this.flatrate,
    required this.rent,
    required this.buy,
  });

  /// JustWatch/TMDB link for this title in the region, or null.
  final String? link;

  /// Streaming (subscription) providers.
  final List<WatchProvider> flatrate;

  /// Rent providers.
  final List<WatchProvider> rent;

  /// Buy providers.
  final List<WatchProvider> buy;

  /// Whether there is any provider in any supported group.
  bool get hasAnyProvider =>
      flatrate.isNotEmpty || rent.isNotEmpty || buy.isNotEmpty;

  /// Parses the region entry from a TMDB watch/providers response.
  ///
  /// Returns null if [region] is missing or the entry is not a map.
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

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is WatchProviderCountry &&
            runtimeType == other.runtimeType &&
            link == other.link &&
            _listEquals(flatrate, other.flatrate) &&
            _listEquals(rent, other.rent) &&
            _listEquals(buy, other.buy);
  }

  @override
  int get hashCode => Object.hash(
        link,
        Object.hashAll(flatrate),
        Object.hashAll(rent),
        Object.hashAll(buy),
      );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
