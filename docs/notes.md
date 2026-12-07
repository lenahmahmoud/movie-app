# CineLog — Development Notes

## Versions

- Flutter: 3.47.6 (stable)
- Dart: 3.13.5

Resolved package versions (from `pubspec.lock` after `flutter pub add`):

- firebase_core: 5.2.0
- firebase_auth: 7.1.0
- cloud_firestore: 7.2.0
- flutter_riverpod: 3.5.0
- go_router: 18.1.5
- dio: 5.11.1
- cached_network_image: 4.1.1
- shared_preferences: 2.5.6
- intl: 0.20.3
- url_launcher: 6.3.3
- flutter_lints: 6.0.0 (dev)
- mocktail: 1.0.5 (dev)
- fake_cloud_firestore: 4.5.0 (dev)
- firebase_auth_mocks: 0.16.0 (dev)

## Differences from guide

- No code generation is used anywhere: no `freezed`, `json_serializable`, or
  `build_runner`. Models are plain Dart classes.
- `flutter_lints` was already present in `dev_dependencies` and
  `analysis_options.yaml` already includes `package:flutter_lints/flutter.yaml`,
  so no change was needed to enable it.
- Display name set per platform: `android:label="CineLog"` in
  `android/app/src/main/AndroidManifest.xml` and
  `CFBundleDisplayName="CineLog"` in `ios/Runner/Info.plist`.

## Decisions

- `android/gradle.properties` keeps `kotlin.incremental=false` (project on
  D:, pub cache on C:).
- `lib/firebase_options.dart` and `android/app/google-services.json` already
  exist from `flutterfire configure`; not regenerated.
- `env.json` is never committed; `env.example.json` ships without a secret.
- `tmdbReadToken` is a top-level `const String` in `lib/core/config/env.dart`
  populated via `String.fromEnvironment('TMDB_READ_TOKEN')`; an empty token
  renders a "Missing TMDB token" screen telling the user to run
  `flutter run --dart-define-from-file=env.json`.
- Widgets talk only to Riverpod providers, providers to repositories,
  repositories to SDKs; repositories are abstract classes with one
  implementation; user id always comes from `FirebaseAuth.currentUser`.
- No Google/social sign-in and no password reset: email/password auth only.
- Material 3 theme; `flutter analyze` must have zero issues.
- Debug only, Android + iOS, no deployment.
- For Phase 8: watchlist index scope is COLLECTION (not a collection group);
  reviews index: movieId ASC, rating ASC.
