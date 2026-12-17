# CineLog (movie-app) — Project Documentation

## 1. Project overview

**CineLog** is a Flutter movie discovery and tracking app built around the TMDB (The Movie Database) API and Firebase.

### What the app does
- **Authentication**: Users can register and sign in with email/password (Firebase Auth). A Firestore user profile document is created on registration.
- **Browse movies (TMDB)**: Home shows a featured/hero banner and movie sections (Trending This Week, Now Playing, Popular, Top Rated).
- **Search (TMDB)**: Search movies by text (debounced). Supports pagination/infinite scroll.
- **Movie details (TMDB)**: Shows poster/backdrop, title, year/runtime, rating/vote count, tagline, genres, overview (expand/collapse), and cast.
- **Watchlist (Firestore)**: Signed-in users can add movies to a watchlist, mark as watched/planned, remove with undo, and view Planned/Watched tabs with counts.
- **Reviews (Firestore)**: Signed-in users can create/update/delete one review per movie (rating 0.5–5.0, optional text, spoiler flag). Movie details shows rating summary and recent reviews; users can view all reviews for a movie and manage their own reviews.
- **Profile & settings**: Profile shows avatar/initials, name/bio/email/member-since, and stats (watched/planned/reviews). Settings contains only sign out and delete account (with re-authentication and data cleanup).

### Main features (summary)
- Email/password auth + auth gate
- TMDB movie browsing, search, details
- Watchlist with planned/watched states
- Per-movie reviews with rating summary
- Profile view and account deletion
- Single dark theme

### Target platforms
- **Android**: configured (Firebase Android config present, Android manifest/Gradle set up).
- **iOS**: iOS folder and Firebase iOS config entry exist; debug only (not verified in this environment).
- **Web/Windows/macOS/Linux**: not configured in `lib/firebase_options.dart`.

> Note: The repository folder is `movie-app`, while the Flutter package name in `pubspec.yaml` is `cinelog`.

---

## 2. Tech stack

### Flutter / Dart
- **Dart SDK constraint**: `^3.10.7` (`pubspec.yaml` -> `environment.sdk`)
- **Flutter version**: Not pinned in the repo.

### Packages (`pubspec.yaml`)

| Package | Why it is used |
|---|---|
| `flutter` (SDK) | Core Flutter framework. |
| `cupertino_icons` | iOS-style icon set (available; Material icons are mainly used). |
| `firebase_core` | Initializes Firebase in `main.dart` before app startup. |
| `dio` | HTTP client for TMDB API calls (`MovieService`). |
| `firebase_auth` | Email/password authentication, auth state stream, re-authentication, account deletion. |
| `cloud_firestore` | Stores/reads user profiles, watchlist items, and reviews. |
| `cached_network_image` | Loads and caches TMDB poster/backdrop/profile images. |
| `intl` | Formats dates (e.g., member since, watchlist/review dates). |
| `material_ui` | UI import used by the codebase (`package:material_ui/material_ui.dart`). |

### Dev dependencies

| Package | Purpose |
|---|---|
| `flutter_test` | Flutter test framework (no `test/` directory currently present). |
| `flutter_lints` | Lint ruleset (included by `analysis_options.yaml`). |

### Other tooling/config
- **Firebase**: configured via `firebase.json`, `lib/firebase_options.dart`, and `android/app/google-services.json`.
- **Firestore rules/indexes**: `firestore.rules`, `firestore.indexes.json`.
- **Linting**: `analysis_options.yaml` uses `package:flutter_lints/flutter.yaml`.

---

## 3. Project structure

### Top-level (important files/folders)

```text
movie-app/
├── android/                  # Android platform project
├── ios/                      # iOS platform project
├── lib/                      # Main Flutter/Dart source code
├── docs/                     # Project notes/checklists/code map
├── pubspec.yaml              # Package metadata and dependencies
├── pubspec.lock              # Locked dependency versions
├── analysis_options.yaml     # Lint/analyzer configuration
├── README.md                 # Basic project readme
├── env.example.json          # Example env file (TMDB token key placeholder)
├── env.json                  # Local env file with secrets (NOT committed)
├── firebase.json             # FlutterFire/Firebase project config mapping
├── firestore.rules           # Firestore security rules
├── firestore.indexes.json    # Firestore index definitions
└── DOCUMENTATION.md          # This file
```

### `lib/` tree

```text
lib/
├── main.dart                         # App entry point: Firebase init, MaterialApp (dark theme), token gate
├── firebase_options.dart             # Generated Firebase platform options
├── constants.dart                    # App-wide constants (TMDB/Firestore/validation)
├── theme.dart                        # Dark Material 3 theme and color constants
├── validators.dart                   # Form validators
├── errors.dart                       # AppError + friendly error mapping
├── models/
│   ├── movie.dart                    # Movie + MoviePage models; TMDB JSON parsing helpers
│   ├── movie_details.dart            # MovieDetails + CastMember models
│   ├── watchlist_item.dart           # WatchlistItem model + WatchStatus enum
│   ├── review.dart                   # Review model + RatingSummary
│   └── user_profile.dart             # UserProfile model
├── services/
│   ├── auth_service.dart             # Firebase Auth actions
│   ├── movie_service.dart            # TMDB Dio client + endpoints
│   ├── watchlist_service.dart        # Firestore watchlist CRUD/streams
│   ├── review_service.dart           # Firestore review CRUD/streams
│   └── profile_service.dart          # Profile stream + delete-all-user-data
├── screens/
│   ├── auth_gate.dart                # Auth/profile gate
│   ├── splash_screen.dart            # Loading splash with timeout + retry
│   ├── login_screen.dart             # Login form
│   ├── register_screen.dart          # Registration form
│   ├── main_screen.dart              # Bottom nav shell (4 tabs)
│   ├── home_screen.dart              # Home feed (hero + TMDB sections)
│   ├── search_screen.dart            # TMDB search with debounce/pagination
│   ├── movie_details_screen.dart     # Movie details, watchlist actions, community reviews
│   ├── watchlist_screen.dart         # Planned/Watched tabs
│   ├── movie_reviews_screen.dart     # All reviews for a movie
│   ├── write_review_screen.dart      # Create/edit/delete own review
│   ├── my_reviews_screen.dart        # Current user's reviews
│   ├── profile_screen.dart           # Profile info/stats/navigation
│   └── settings_screen.dart          # Sign out and delete account
└── widgets/
    ├── loading_view.dart
    ├── error_view.dart
    ├── empty_view.dart
    ├── poster_image.dart
    ├── movie_card.dart
    ├── rating_stars.dart
    ├── review_card.dart
    └── scroll_arrows.dart
```

---

## 4. Architecture

- **UI layer**: Flutter widgets with local state via `setState`.
- **State management (built-in only)**: `setState`, `StreamBuilder` for Firebase/Auth/Firestore streams, `FutureBuilder` for one-off async loads.
- **Service layer**: plain Dart classes (`AuthService`, `MovieService`, `WatchlistService`, `ReviewService`, `ProfileService`).
- **Model layer**: plain data classes with parsing/mapping helpers.
- **Navigation**: `Navigator.push` / `MaterialPageRoute` / `pop`; `MainScreen` uses `NavigationBar` + `IndexedStack`.
- **No** Riverpod, Provider package, Bloc, GetX, or go_router.

---

## 5. API integration (TMDB)

- **Base URL**: `https://api.themoviedb.org/3`
- **Image base URL**: `https://image.tmdb.org/t/p/` (sizes used: `w185`, `w500`, `w780`)
- **Auth**: `Authorization: Bearer <TMDB_READ_TOKEN>` (from `--dart-define-from-file=env.json`)
- **Default param**: `language=en-US`

### Endpoints used

| Feature | Endpoint | Notes |
|---|---|---|
| Trending movies | `GET /trending/movie/week` | Home section |
| Popular movies | `GET /movie/popular` | `page` |
| Now playing | `GET /movie/now_playing` | `page` |
| Top rated | `GET /movie/top_rated` | `page` |
| Search movies | `GET /search/movie` | `query`, `page`, `include_adult=false` |
| Movie details | `GET /movie/{id}` | `append_to_response=credits` |

### Token/config loading
- `lib/main.dart` reads: `String.fromEnvironment('TMDB_READ_TOKEN')`.
- If the token is empty, the app shows `MissingTokenScreen`.
- Do not commit real TMDB token values.

---

## 6. Data model (Firestore)

| Collection / document | Purpose | Key fields |
|---|---|---|
| `users/{uid}` | User profile | `displayName`, `bio`, `createdAt`, `updatedAt` |
| `users/{uid}/watchlist/{movieId}` | Watchlist item | `movieId`, `title`, `posterPath`, `releaseDate`, `voteAverage`, `status`, `addedAt`, `watchedAt` |
| `reviews/{movieId}_{uid}` | One review per user per movie | `movieId`, `movieTitle`, `moviePosterPath`, `userId`, `userName`, `rating`, `text`, `hasSpoilers`, `createdAt`, `updatedAt` |

---

## 7. Setup and run

### Prerequisites
- Flutter SDK installed (Dart SDK compatible with `^3.10.7`)
- Android Studio / Android SDK or a physical Android device
- Firebase project configured for this app
- A TMDB API Read Access Token (v4)

### Install dependencies
```bash
flutter pub get
```

### Create `env.json`
Copy `env.example.json` to `env.json` and set your token:

```json
{
  "TMDB_READ_TOKEN": "YOUR_TMDB_READ_ACCESS_TOKEN_HERE"
}
```

### Run
```bash
flutter run --dart-define-from-file=env.json
```

### Build a release APK
```bash
flutter build apk --release --dart-define-from-file=env.json
```

---

## 8. Notes / known issues

- **`material_ui: any`**: the code imports `package:material_ui/material_ui.dart` instead of Flutter's standard material import. This is an unusual dependency; verify it resolves in your environment.
- **Android release signing** uses debug keys in Gradle (needs proper release signing for production).
- **Firebase options** are configured for Android/iOS only.
- **No tests present**: there is no `test/` directory.
- **Profile validation message mismatch**: `ProfileService` is not used for profile editing anymore; display-name validation for registration lives in `validators.dart`.
- **Stray files** (`del`, `dir`) may exist in the project root (not used by the app).
