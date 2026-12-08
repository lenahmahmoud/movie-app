# CineLog �?" Development Notes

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

## Phase 6 �?" Reviews (implementation notes)

- Added review domain (`Review`, `RatingSummary`, `ReviewRepository`) and
  Firestore implementation (`ReviewRepositoryImpl`) under `lib/features/reviews/`.
- Review document ID is deterministic: `<movieId>_<uid>` (no query-then-insert).
- `save()` validates rating/text (A9) before write, trims text, uses a Firestore
  transaction; creates with server timestamps, updates preserve
  `createdAt`/`userId`/`movieId` and refresh `updatedAt`/`userName`/rating/text/hasSpoilers.
- `delete()` removes only the current user's review doc (`movieId_uid`).
- Added Riverpod providers: `reviewRepositoryProvider`, `movieReviewsProvider`,
  `myReviewProvider`, `myReviewsProvider`, `ratingSummaryProvider`, and
  `ReviewEditor` (`AsyncNotifier`) for save/delete with provider invalidation.
- UI: Movie Details Community section (average/count, up to 3 previews, see-all,
  write/edit action), Write/Edit Review screen (`/movie/:id/review`),
  Movie Reviews screen (`/movie/:id/reviews`), My Reviews screen (`/profile/reviews`).
- Spoiler reviews are hidden behind "Spoiler - tap to reveal" until tapped.
- Own review is pinned first on Movie Reviews and labeled "You" with edit action.
- No new packages added.

### Small Phase 0�?"5 hardening applied during Phase 6 integration
- `WatchlistRepositoryImpl.watch()` / `watchOne()` now map stream errors via
  `mapError(...)` (consistent with A8/repository error mapping).
- `watchlist_screen.dart` error display now uses `AppException.message` (no raw exception text).

### Tests executed (automated)
- `dart format` on changed/new Phase 6 + integration files.
- `flutter analyze` �?" **No issues found**.
- `flutter test` (full suite) �?" **All tests passed (163 passed, 0 failed)**.
- `git diff --check` �?" no issues.

### Manual / Firebase verification still required
- Real Firebase Auth/Firestore end-to-end (two accounts reviewing same movie,
  permission/rules behavior, console doc IDs) was **not** executed here.
- Emulator runtime smoke test for Phase 6 flows was **not** executed in this run
  (no emulator launch performed during this implementation pass).
- `env.json` was not read/modified; ensure it remains local and ignored.

## Phase 8 — Security rules, indexes, states, polish

### Firestore rules
- Replaced reference rules with tightened rules in `firestore.rules` (still no permissive allow-all).
- Users (`users/{uid}`): signed-in read; owner-only create/update/delete; field allowlist (`displayName`, `bio`, `createdAt`, `updatedAt`); displayName 2-40 chars; bio <=160; `createdAt` immutable on update; timestamps required.
- Watchlist (`users/{uid}/watchlist/{movieId}`): owner-only read/create/update/delete; field allowlist; doc `movieId` must match path; title/poster/releaseDate/voteAverage/status/addedAt/watchedAt validated; status only `planned|watched`; watchedAt required when watched and null when planned; updates cannot change movie identity/metadata/addedAt.
- Reviews (`reviews/{movieId}_{uid}`): signed-in read (community reviews); create requires auth owner, deterministic doc id `<movieId>_<uid>`, valid movie/user/title/rating/text/hasSpoilers/timestamps, field allowlist. Update requires owner, immutable userId/movieId/movieTitle/moviePosterPath/createdAt, valid userName/rating/text/hasSpoilers/updatedAt. Delete requires owner.
- Rating 0.5-step (0.5 increments) cannot be reliably enforced in Firestore rules; it is validated by the app (`validateRating`) before writes.

### Firestore indexes
- `firestore.indexes.json` contains required indexes:
  1. `reviews` (COLLECTION): `movieId` ASC, `createdAt` DESC (movie reviews query: `where movieId ==` + `orderBy createdAt desc`).
  2. `reviews` (COLLECTION): `userId` ASC, `createdAt` DESC (my reviews query: `where userId ==` + `orderBy createdAt desc`).
  3. `reviews` (COLLECTION): `movieId` ASC, `rating` ASC (added defensively; runtime logs previously reported this missing index; current `summary()` code uses `where movieId ==` + aggregate `average(rating)/count()` and does not itself require this composite index, but config is kept for safety).
  4. `watchlist` (COLLECTION): `status` ASC, `addedAt` DESC (Phase 8 spec requirement; current watchlist query is `users/{uid}/watchlist.orderBy(addedAt desc)` with no status filter, so this composite is not required by current code but kept as specified).
- No duplicate indexes added; existing valid indexes preserved.
- Index config is local only; not deployed/verified/enabled in Firebase Console by this run.

### Index error handling (8.2)
- `mapFirebaseException` returns generic user-safe messages (no Firestore console/index URL leaked to UI).
- Firestore/FirebaseException details are logged with `debugPrint` in debug mode only (including failed-precondition index-link messages) for diagnosis.
- Review repository stream/future failures also log debug context (movieId/uid) in debug mode.

### Manual security check list (Rules Playground / emulator) — NOT EXECUTED
Status: pending manual verification (Firebase Emulator not run; Java not available in this environment; no authenticated Firebase deploy performed).

| Check | Expected | Result |
|---|---|---|
| signed-out read of /reviews/x | denied | PENDING MANUAL |
| user A writes users/B | denied | PENDING MANUAL |
| user A creates review with userId B | denied | PENDING MANUAL |
| user A creates review with id not matching `<movieId>_<A>` | denied | PENDING MANUAL |
| user A updates user B's review | denied | PENDING MANUAL |
| user A reads user B's watchlist | denied | PENDING MANUAL |
| rating 6 or text of 2001 chars | denied | PENDING MANUAL |

### Offline behavior (8.5)
- Firestore offline persistence remains default (SDK default; no code disables it).
- TMDB-backed screens use existing error/retry states for network failures.
- Manual airplane-mode verification not executed in this environment.

### UI/performance pass (8.4/8.6) — code inspection notes
- Existing screens keep loading/empty/error/retry states from Phases 0-7; no fake-empty-on-error pattern introduced.
- Review streams remain Firestore snapshot-based (no manual invalidation of stream providers on save/delete; only summary future invalidated).
- No permissive rule exists in repo.
- Full manual 360x640/textScale 1.5/airplane-mode/emulator navigation pass not executed in this environment.

### Automated checks run
- `dart format` on changed Dart files.
- `flutter analyze`: No issues found.
- `flutter test`: all tests passed (see final report for count).
- `git diff --check`: exit 0.

### Manual/Firebase steps still required
- Run Firebase Rules Playground/emulator security checks listed above against `firestore.rules`.
- Confirm required Firestore indexes exist/enabled in active Firebase project (`cinelog-7a01d`) before relying on review/watchlist queries in production.
- If deploying via CLI, verify selected project is `cinelog-7a01d` first (`firebase use`), then deploy only intended targets.
- Run emulator/runtime smoke test for auth, movies, watchlist, reviews, profile, settings, theme persistence, and account deletion.
