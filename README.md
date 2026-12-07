# CineLog

CineLog is a Flutter movie watchlist and reviews app for Android and iOS
(debug only). Signed-in users browse movies from TMDB, keep a watchlist
(planned/watched) and write one star-rated review per movie that other users
can read.

## Stack

- Flutter, Dart 3
- flutter_riverpod (no codegen), go_router, dio
- Firebase Auth (email/password only) + Cloud Firestore
- TMDB API
- cached_network_image, shared_preferences, intl, url_launcher

## Prerequisites

- Flutter SDK (3.47.6 or newer), Dart 3.13.5
- An Android emulator or iOS simulator/device
- A Firebase project with Authentication (Email/Password) and Firestore enabled
- A TMDB account and a TMDB read access token (v4)

## Getting a TMDB token

1. Create an account at https://www.themoviedb.org/
2. Go to Account → Settings → API and request a developer API key.
3. From the API page, copy the "Read Access Token (v4)" — this is the
   `TMDB_READ_TOKEN`.

## Creating env.json

1. Copy `env.example.json` to `env.json`:
   ```
   copy env.example.json env.json
   ```
2. Paste your TMDB read access token into `env.json`:
   ```json
   {"TMDB_READ_TOKEN": "your-token-here"}
   ```

`env.json` contains a secret and is listed in `.gitignore`. Never commit it.

## Running the app

```sh
flutter pub get
flutter run --dart-define-from-file=env.json
```

Without `env.json` (or with an empty token) the app shows a "Missing TMDB
token" screen explaining the command above.

Firebase configuration (`lib/firebase_options.dart` and
`android/app/google-services.json`) is already set up for the
`cinelog-7a01d` Firebase project (Android and iOS).

## Running tests

```sh
flutter test
```

## Static analysis

```sh
flutter analyze
```

Must report zero issues.

## Folder layout

```
lib/
  main.dart            # Entry point: Flutter bindings, Firebase init, ProviderScope
  app.dart             # CineLogApp: missing-token screen or CineLog home
  firebase_options.dart# FlutterFire configuration (generated)
  core/
    config/            # env.dart: TMDB_READ_TOKEN from dart-define
    errors/
    network/
    router/            # go_router configuration
    theme/             # Material 3 theme
    utils/
    widgets/           # Shared widgets
  features/
    auth/{data,domain,presentation}
    movies/{data,domain,presentation}
    watchlist/{data,domain,presentation}
    reviews/{data,domain,presentation}
    profile/{data,domain,presentation}
    settings/{data,presentation}
test/
  app_smoke_test.dart  # Smoke test that does not need real Firebase
```

Other files:

- `env.example.json` — template for `env.json` (no secret)
- `firestore.rules` — Cloud Firestore security rules
- `docs/notes.md` — versions, differences from guide, decisions
- `.gitignore` — excludes `env.json`, logs, Firebase config, keystores
