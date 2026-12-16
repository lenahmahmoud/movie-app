# CineLog parity checklist

Source of truth: `old_code/lib_old/` (original Riverpod/go_router version).
Goal: the simplified rewrite must look and behave exactly the same to the user.

## Stage 1 â€” foundation + authentication

### Splash screen (`/splash` concept / shown while auth resolves)
- [x] Shows centered "CineLog" title (fontSize 40, bold) and loading indicator.
- [x] While auth is loading, shows `CircularProgressIndicator` (LoadingView).
- [x] After 8 seconds still loading: shows "Sign-in is taking longer than expected." + Retry button.
- [x] On auth stream error: shows error message ("Something went wrong." for unknown) + Retry.
- [x] Retry invalidates/restarts auth check and restarts timeout timer.
- [x] Timer cancelled on dispose.

### Login screen
- [x] AppBar title "Login".
- [x] "Welcome back" headline and "Sign in to your account" subtitle.
- [x] Email field: label "Email", hint "you@example.com", email keyboard, next action, autofill email, validated (required, max 254, valid format with @ and domain dot).
- [x] Password field: label "Password", hint "Enter your password", obscured by default, show/hide toggle with tooltip "Show password"/"Hide password", done action submits, autofill password, required validation.
- [x] "Sign in" elevated button full width height 48; disabled while loading; shows spinner (24x24 stroke 2) while loading.
- [x] "Create account" text button navigates to Register; disabled while loading.
- [x] Error shown as SnackBar with error color background; previous SnackBars cleared.
- [x] Keyboard done submits sign in.

### Register screen
- [x] AppBar title "Register".
- [x] "Create account" headline and "Join CineLog" subtitle.
- [x] Display name field: label "Display name", hint "Ada Lovelace", next action, name autofill, validated 2-40 chars trimmed.
- [x] Email field: label "Email", hint "you@example.com", email keyboard, next action, validated.
- [x] Password field: label "Password", hint "Enter your password", obscured toggle, next action, validated (8-64, at least one letter and one digit).
- [x] Confirm password field: label "Confirm password", hint "Re-enter your password", obscured toggle, done submits, validates required and matches password.
- [x] "Create account" button full width height 48; spinner while loading; disabled while loading.
- [x] "Already have an account? Back to login" text button pops back; disabled while loading.
- [x] Error shown as SnackBar (error color), clears previous.
- [x] Successful registration goes to Home (and does not leave Register until Firestore profile write succeeds; on failure Auth user rolled back and error shown).

### Auth gate / navigation shell
- [x] Missing TMDB token shows MissingTokenScreen (AppBar "CineLog", error icon, "Missing TMDB token", "flutter run --dart-define-from-file=env.json").
- [x] Signed out -> Login. Signed in -> MainScreen with 4 tabs.
- [x] Bottom NavigationBar destinations: Home (home icon), Search (search icon), Watchlist (list icon), Profile (person icon).
- [x] Tabs use IndexedStack so tab state is kept.
- [x] Sign out returns to Login and clears pushed screens (Back cannot reach protected screens).
- [x] Default Material page transitions (no go_router custom transitions).

### Theme
- [x] Dark and light themes use same colors/shapes as before (dark: bg 0xFF0B1120, surface 0xFF151F32, elevated 0xFF1E2D45, accent 0xFF3B82F6; light: purple 0xFF8B5CF6, bg 0xFFF9FAFB).
- [x] Theme mode persisted in SharedPreferences key `theme_mode` (values system/light/dark), loaded before runApp.

## Stage 2 â€” movies from TMDB
### Home
- [x] AppBar "CineLog".
- [x] Pull-to-refresh refreshes trending/now playing/popular/top rated/genres.
- [x] Genre chips row (HomeGenreChips) with selected genre filtering.
- [x] When selected genre has no matches across loaded sections (and none loading/error-empty case) shows "No movies in this genre right now." / "Try another genre or check back later." with movie_filter_outlined icon.
- [x] Hero banner: featured first trending movie (or first matching genre) with backdrop, gradient, "Featured" label, title, star rating, year; taps to movie details. Loading shows card-sized loading; error hides hero.
- [x] Sections: "Trending This Week", "Now Playing", "Popular", "Top Rated" each with own loading/error/retry/empty states; independent failures.
- [x] Empty section: "No movies found" / "Check back later for new titles." (hidden when genre-filtered and no match).
- [x] Horizontal movie lists, cards tappable to details.

### Search
- [x] AppBar "Search".
- [x] Search field hint "Search movies...", prefix search icon, clear button when text not empty, textInputAction search.
- [x] Filters button (tune icon) opens filter sheet; active filter shows small primary dot.
- [x] Idle state (query < 2 chars and no active filters): "Search for a movie" / "Type at least 2 characters to start searching."
- [x] 500ms debounce, min 2 chars, old responses ignored.
- [x] Loading/error/empty states. Empty with query: `No movies found for '...'` / "Try a different search term.". Empty with filters: "No movies match your filters." / "Try adjusting or resetting your filters."
- [x] Grid 2 columns (<700px) or 3 columns; aspect ratio 0.54; pagination near end; loading-more indicator.
- [x] Tap card opens details. Scroll dismisses keyboard.

### Movie details
- [x] Loading: AppBar "Movie details" + loading. Not found: "Movie not found" screen with back button.
- [x] Sliver app bar with backdrop image, title, back button, rating badge.
- [x] Main info: poster, title, year â€¢ runtime, stars + numeric vote, vote count, tagline, genres chips.
- [x] Overview with "Read more"/"Read less" (threshold >160 chars), "No overview available." when empty.
- [x] Cast horizontal list with avatar/initials, name, character; "No cast information available." when empty.
- [x] Trailer button "Watch trailer" opens YouTube external; SnackBar "Could not open the trailer." on failure.
- [x] Community section: real reviews (summary/previews/buttons wired to review screens).
- [x] Where to watch section preserved.
- [x] Watchlist action area (Stage 3): Add/Mark as watched/Watched/Remove with labels, spinners, Undo restore.

## Stage 3 â€” watchlist
- [x] Details action bar states: not in watchlist => "Add to watchlist" + "Mark as watched"; planned => "Mark as watched" + "Remove"; watched => "Watched" (toggles to planned) + "Remove".
- [x] Loading spinners on actions, disabled while loading.
- [x] Remove shows SnackBar "Removed from watchlist" with Undo restoring same status and addedAt.
- [x] Add/mark watched success SnackBars: "Added to watchlist", "Marked as watched", "Moved to planned".
- [x] Not signed in message: "Please sign in to use your watchlist."
- [x] Watchlist screen: AppBar "My Watchlist", 2 tabs "Want to watch (n)" / "Watched (n)".
- [x] Planned empty: bookmark icon, "Your watchlist is empty", "Discover movies and save the ones you want to watch.", "Explore movies" button to Search tab.
- [x] Watched empty: check_circle_outline, "You haven't marked any movies as watched yet.", "Movies you mark as watched will appear here."
- [x] Item: poster, title, year, star + vote, "Added <date>", watched date when watched, status chip Planned/Watched, chevron.
- [x] Swipe to remove with confirm dialog "Remove from watchlist?" / "Remove \"title\"..." Cancel/Remove, Undo SnackBar "Removed \"title\"".
- [x] Watched list sorted by watchedAt desc (nulls last).

## Stage 4 â€” reviews
- [x] Details community block shows summary/loading/error/retry, up to 3 previews, "No reviews yet" when count 0.
- [x] Write/Edit Review: movie header, "Your rating" + stars (size 36), rating required error "Rating is required.", review text optional max 2000 with counter, "Contains spoilers" switch.
- [x] Save button label "Save review"/"Update review", delete button "Delete review" with confirm.
- [x] Discard changes confirm on back when changed.
- [x] SnackBars: "Review saved"/"Review updated"/"Review deleted".
- [x] Movie Reviews screen: title = movie title, summary header, own review sorted first, "You" marker/edit on own card, empty state with "Write a review".
- [x] My Reviews: "My Reviews" title, empty state with "Find a movie" to search, delete via swipe confirm and popup menu, SnackBar "Review deleted".

## Stage 5 â€” profile, settings, cleanup
- [x] Profile: avatar with initials/color, display name, bio, email, "Member since <Month Year>", stats Watched/Want to watch/Reviews.
- [x] Buttons: "Edit profile", "My reviews", "Settings".
- [x] Edit Profile: display name max 40, bio max 160, Save disabled when unchanged/invalid/saving, progress "Saving profile and updating your reviews...", SnackBar "Profile updated".
- [x] Settings: Appearance System/Light/Dark segmented button; About card "CineLog v1.0.0" + TMDB attribution sentence.
- [x] Sign out confirm dialog "Sign out?" / "You can sign back in later." Cancel/Sign out.
- [x] Delete account flow: confirm dialog -> password dialog -> reauthenticate -> delete data -> delete auth user; loading indicators; specific error messages; SnackBar "Account deleted".
- [x] Sign out/delete returns to Login and clears stack.
- [x] old_code removed, no test/ folder, README/docs updated, docs/code_map.md created.
- [x] No Riverpod/go_router left, no secret in repo, flutter analyze clean.



## Intentional additions (not in the old app)

- [x] Home horizontal movie sections (Trending, Now Playing, Popular, Top Rated) have left/right arrow buttons for scrolling. Each section uses its own ScrollController; arrows scroll ~80% of visible width with a 300 ms animation. Arrows are overlaid at left/right edges, vertically centered, with semi-transparent circular background, 48x48 tap target, and tooltips ("Scroll left" / "Scroll right"). Left arrow hides at start, right at end, and both hide when loading/error/empty/too short to scroll. Swipe scrolling still works.
