# CineLog code map

This file explains what each Dart file does and how the main flows work.

## Files (what each one does)

### Root

- `lib/main.dart` — App entry point. Initializes Firebase, loads saved theme mode, creates the global `themeModeNotifier`, and runs `MaterialApp`.
- `lib/firebase_options.dart` — Firebase configuration generated for this project. Do not hand-edit.
- `lib/constants.dart` — App constants (Firestore collection names, TMDB URLs/image sizes, validation limits, app version).
- `lib/theme.dart` — Light and dark `ThemeData` and the app colors used by the UI.
- `lib/validators.dart` — Small form validation functions (email, password, name, bio, review text, rating).
- `lib/errors.dart` — Turns Firebase/Dio/other errors into friendly user messages (`friendlyErrorMessage`) and a small `AppError` type.

### Models

- `lib/models/movie.dart` — `Movie` and `MoviePage` models for TMDB list results, plus defensive JSON parsing helpers.
- `lib/models/movie_details.dart` — `MovieDetails` and `CastMember` models for the movie details screen.
- `lib/models/genre.dart` — `Genre` model used by Home/Search filters.
- `lib/models/search_filters.dart` — Search filter/sort state (`SearchFilters`, `SearchSortBy`).
- `lib/models/watch_provider.dart` — "Where to watch" provider models parsed from TMDB watch-provider data.
- `lib/models/watchlist_item.dart` — `WatchlistItem` model and `WatchStatus` enum (`planned` / `watched`).
- `lib/models/review.dart` — `Review` model and `RatingSummary` for movie reviews.
- `lib/models/user_profile.dart` — `UserProfile` model for the Firestore user document.

### Services

- `lib/services/auth_service.dart` — Firebase Auth actions: sign in, register, sign out, reauthenticate, delete account. Register also creates `users/{uid}` and rolls back the Auth user if profile write fails.
- `lib/services/movie_service.dart` — TMDB API calls with Dio (trending/popular/now playing/top rated/search/discover/details/watch providers).
- `lib/services/watchlist_service.dart` — Firestore watchlist reads/writes for the signed-in user (watch list/item, add, mark watched, set status, remove, restore).
- `lib/services/review_service.dart` — Firestore review reads/writes (watch reviews, save/update with validation, delete, rating summary).
- `lib/services/profile_service.dart` — Profile reads/updates and account-data deletion. Updating profile also updates review `userName` values in batches.

### Screens

- `lib/screens/auth_gate.dart` — Decides what to show: Splash while loading, Login/Register flow when signed out, MainScreen when signed in and profile doc exists.
- `lib/screens/splash_screen.dart` — Splash/loading screen with 8-second timeout and Retry.
- `lib/screens/login_screen.dart` — Login form (email/password), validation, sign-in button, link to Register.
- `lib/screens/register_screen.dart` — Register form (name/email/password/confirm), validation, creates account.
- `lib/screens/main_screen.dart` — Bottom `NavigationBar` + `IndexedStack` with 4 tabs (Home, Search, Watchlist, Profile).
- `lib/screens/home_screen.dart` — Home page with genre chips, hero banner, and 4 movie sections; each section loads independently with Retry.
- `lib/screens/search_screen.dart` — Movie search with debounce, filters, pagination, and loading/empty/error states.
- `lib/screens/movie_details_screen.dart` — Movie details page (TMDB info, cast, trailer, where to watch, watchlist actions, community reviews).
- `lib/screens/watchlist_screen.dart` — User watchlist with Planned/Watched tabs, swipe remove, Undo, and empty states.
- `lib/screens/write_review_screen.dart` — Write/edit review form (rating, text, spoilers, save/delete, discard confirmation).
- `lib/screens/movie_reviews_screen.dart` — All reviews for a movie, summary header, own review first.
- `lib/screens/my_reviews_screen.dart` — Current user's reviews list with delete actions.
- `lib/screens/profile_screen.dart` — Profile page with avatar/stats and buttons to Edit Profile, My Reviews, Settings.
- `lib/screens/edit_profile_screen.dart` — Edit display name/bio and save profile.
- `lib/screens/settings_screen.dart` — Theme selection, About info, sign out, and delete-account flow.

### Widgets (shared)

- `lib/widgets/loading_view.dart` — Centered loading spinner.
- `lib/widgets/error_view.dart` — Error message with optional Retry button.
- `lib/widgets/empty_view.dart` — Empty-state icon/title/subtitle/action.
- `lib/widgets/poster_image.dart` — Movie poster image with placeholder.
- `lib/widgets/movie_card.dart` — Movie card used in lists/grids.
- `lib/widgets/rating_stars.dart` — Star rating display/input (0.5 steps).
- `lib/widgets/review_card.dart` — Review card with spoiler reveal and own-review actions.

## Main flows (plain steps)

### Login flow

1. `main.dart` starts Firebase, loads theme mode, and shows `CineLogApp`.
2. `AuthGate` listens to `FirebaseAuth.authStateChanges()` with a `StreamBuilder`.
3. If there is no signed-in user, `AuthGate` shows `LoginScreen`.
4. User enters email/password and taps **Sign in**.
5. `LoginScreen` validates the form and calls `AuthService.signIn()`.
6. When sign-in succeeds, Firebase auth state changes; `AuthGate` sees the user and their profile doc, then shows `MainScreen`.

### Home flow

1. `MainScreen` shows the Home tab inside an `IndexedStack`.
2. `HomeScreen` loads genres and 4 movie lists from `MovieService` (TMDB) using separate state/futures.
3. Each section shows loading, data, or error with Retry independently.
4. User can pull to refresh, filter by genre chips, and tap a movie card.
5. Tapping a movie opens `MovieDetailsScreen` with `Navigator.push`.

### Watchlist flow

1. On `MovieDetailsScreen`, `_WatchlistActionArea` listens to `WatchlistService.watchItem(uid, movieId)` with a `StreamBuilder`.
2. The buttons change based on status: Add / Mark as watched / Watched / Remove.
3. Actions call `WatchlistService` methods (`addToWatchlist`, `markAsWatched`, `setStatus`, `remove`).
4. Removing shows a SnackBar with **Undo**; Undo calls `restore()` with the original item.
5. `WatchlistScreen` listens to `watchWatchlist(uid)` and shows Planned/Watched tabs with counts and empty states.

### Review flow

1. On `MovieDetailsScreen`, the Community section loads rating summary (`FutureBuilder`) and recent reviews (`StreamBuilder`).
2. User taps **Write a review** / **Edit your review** to open `WriteReviewScreen`.
3. `WriteReviewScreen` loads the current user's review, validates rating/text, and saves with `ReviewService.saveReview()`.
4. Saving uses Firestore doc id `movieId_uid`; creating keeps `createdAt`, updating keeps it and refreshes `updatedAt`.
5. `MovieReviewsScreen` shows all reviews (own review first). `MyReviewsScreen` shows the current user's reviews and allows delete with confirmation.
