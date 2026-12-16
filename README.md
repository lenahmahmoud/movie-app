# CineLog

CineLog is a Flutter movie watchlist and reviews app for Android and iOS
(debug only). Signed-in users browse movies from TMDB, keep a watchlist
(planned/watched), and write one star-rated review per movie.

## State management

This project uses only Flutter's built-in state management:

- `setState` for screen state
- `StreamBuilder` for Firebase/Auth/Firestore streams
- `FutureBuilder` for one-time async loads
- one global `ValueNotifier<ThemeMode>` for the app theme

No Riverpod, no Provider package, no Bloc, no GetX, and no go_router.

## Stack

- Flutter / Dart
- Firebase Auth (email/password only) + Cloud Firestore
- TMDB API (Dio)
- cached_network_image, shared_preferences, intl, url_launcher

## Prerequisites

- Flutter SDK installed
- An Android emulator or iOS simulator/device
- A Firebase project with Authentication (Email/Password) and Firestore enabled
- A TMDB read access token (v4)

## Create `env.json`

1. Copy `env.example.json` to `env.json`.
2. Put your TMDB read access token into `env.json`:

```json
{"TMDB_READ_TOKEN": "your-token-here"}
```

`env.json` contains a secret and is listed in `.gitignore`. Never commit it.

## Run the app

```sh
flutter pub get
flutter run --dart-define-from-file=env.json
```

Without `env.json` (or with an empty token) the app shows a "Missing TMDB
token" screen.

Firebase configuration (`lib/firebase_options.dart` and
`android/app/google-services.json`) is already set up for the
`cinelog-7a01d` Firebase project.

## Static analysis

```sh
flutter analyze
```

## Folder layout

```text
lib/
  main.dart            # App entry point, Firebase init, theme loading, MaterialApp
  firebase_options.dart
  constants.dart
  theme.dart
  validators.dart
  errors.dart
  models/
  services/
  screens/
  widgets/
docs/
  parity_checklist.md
  code_map.md
  notes.md
```
