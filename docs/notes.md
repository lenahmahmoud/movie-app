# CineLog - Development Notes

## State management (important)

This simplified version uses only Flutter built-in state management:

- `setState` for screen state
- `StreamBuilder` for Firebase Auth / Firestore streams
- `FutureBuilder` for one-time async loads (for example rating summary)
- one global `ValueNotifier<ThemeMode>` for the app theme (saved in SharedPreferences)

No Riverpod, no Provider package, no Bloc, no GetX, and no go_router.

## Main decisions

- Navigation uses `Navigator.push` / `Navigator.pop` with `MaterialPageRoute`.
- Bottom tabs use `NavigationBar` + `IndexedStack` so tab state is kept.
- Services are plain Dart classes (no abstract repository interfaces).
- Firebase and TMDB calls are made from services, not inside `build()`.
- The TMDB token is read with `String.fromEnvironment('TMDB_READ_TOKEN')`.
- `env.json` is not committed.
- Firestore data model and collection/field names are unchanged.

## Firebase / data

- Users: `users/{uid}`
- Watchlist: `users/{uid}/watchlist/{movieId}`
- Reviews: `reviews/{movieId}_{uid}`
- Review document id is deterministic: `<movieId>_<uid>`

## Manual checks still needed

- Run the app on an emulator with a real TMDB token and Firebase project.
- Verify sign in/register, movie browsing/search/details, watchlist, reviews, profile edit, theme persistence, sign out, and delete account.
- Confirm Firestore rules/indexes in the Firebase project if needed.
