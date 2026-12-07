/// TMDB read access token, injected at build time via:
///   flutter run --dart-define-from-file=env.json
///
/// Never commit a real token. Provide env.example.json without secrets and
/// keep env.json (with the real token) out of git.
const String tmdbReadToken = String.fromEnvironment('TMDB_READ_TOKEN');
