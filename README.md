# Zanzo

**Tagline:** A fleeting remnant of something once beautiful. 

## What is Zanzo?

Sharing everyday moments online often feels risky. Between CCTV, phones recording everything, and social feeds that invite judgment, many people stay quiet about something kind, funny, or beautiful they noticed. Posting on your own profile can feel performative or like you are posting for likes rather than sharing something real. **Zanzo** is for people who still want to capture a moment without being targeted: a short, anonymous note pinned to where it happened. Praise a good deed from a distance, share something small that made you smile, or offer a compliment you are too shy to say in person. Notes expire after seven days, leaving only **a fleeting remnant of something once beautiful**. Others nearby can open the map, glimpse what made someone else happy, and hopefully smile — reminded that small joys are still happening around them.

In practice, Zanzo centres on a map of your surroundings. You can open the app and browse nearby notes without an account. Location is used to show note-pins around you, and notes are only readable within about **100 metres**—roughly the distance where our eyes can still make out details before they begin to blur and distort. If there are no real notes nearby, Zanzo shows a small set of randomly generated notes as a gentle reminder that you are not alone, and that it is also okay to be by yourself. To drop your own note, sign in with email and password, write a short message (up to 100 characters), optionally add a photo and a brief description, and post. The note is pinned to your current GPS position. Your posts appear under **My Notes**, where you can edit them within the first 30 minutes or delete them at any time. Everything expires after seven days, so the map stays a living snapshot rather than a permanent archive.

Zanzo is not about dwelling on the past. It is about noticing what is beautiful while you can—and accepting that those moments inevitably pass. The seven-day limit, the soft-delete, and the anonymous map are deliberate: a gentle cap on how long a note lingers, not an archive to revisit forever.

---

## Main features

- **Map home screen** — Zanzo opens to a map centred on your current location, showing nearby note pins within roughly 100 metres. The map listens to Firestore in real time (`snapshots()`); use **Refresh** to update your GPS fix. If there are no real notes nearby, a small set of demo notes appears so the map never feels empty.
- **Anonymous browsing** — Anyone can open the app and quietly browse nearby notes without creating an account. You only see content that is physically close to you, keeping the experience grounded in real places.
- **Drop a note (Create)** — Sign in, then compose a note (up to **100 characters**, enforced in the UI and in Firestore rules) pinned to your current GPS position, with an optional place label. Empty notes are blocked; the form shows **Dropping…** while GPS, photo upload, and Firestore run. If you are offline, the note is queued on device and uploads when connectivity returns (signed-in only).
- **Photos on notes** — Optional camera or gallery image on create; uploaded to Firebase Storage and shown on the map and in note detail.

- **Read nearby notes (Map)** — Anonymous browsing on the map within ~100 m. Pins update in **real time** via Firestore `snapshots()` (debounced). Tap a pin to read text and an optional photo. Use **Refresh** to re-centre on your current GPS.
- **My notes (Read)** — Signed-in list of your posts via a live Firestore stream, with per-note **expiry countdowns**. Queued offline notes appear as **Waiting to upload** (no edit/delete until synced).
- **Edit & delete (Update / Delete)** — You can edit the text and location label of a note for the first 30 minutes after posting, and soft-delete any of your notes at any time. Changes are confirmed with clear snackbars.
- **Location services** — Zanzo requests location only when it is needed (to view nearby notes or drop a note), and gives clear error messages if services are disabled or permission is denied.
- **Personalisation & theming** — A settings screen lets you switch between light, dark, and system theme, choose whether the map follows the app theme, and customise the colour and icon style of your note pins. UI typography uses **DM Sans** (body) and **Fraunces** (display titles such as the splash **Zanzo** wordmark) via Google Fonts.
- **Screenshots** — Representative UI captures (map light/dark, splash, Settings): place PNGs in [`docs/screenshots/`](docs/screenshots/) when submitting; markers can also use the course APK link below.

- **Account recovery & verification** — Forgot-password email from the sign-in sheet; verification email on sign-up with resend from Settings when not yet verified.
- **Offline posting (signed in)** — Without internet, signed-in users can still compose a note at their GPS position; it is saved on the device and uploads automatically when connectivity returns. The map does not load other people’s notes while offline.
- **Security & rules** — Firestore security rules enforce that anyone can read non-deleted posts, but only the original author can create, edit within the time window, or soft-delete their own notes. Hard deletes are blocked.

---

## Users

### User groups

| Group | Needs | How Zanzo helps |
|-------|--------|-----------------|
| Quiet browsers | Low-pressure way to explore what others noticed nearby | Browse notes anonymously on the map, limited to your real surroundings and a short viewing radius |
| Shy contributors | Share a compliment, small joy, or moment without feeling watched | Sign in to drop an anonymous note pinned to where it happened (optionally with a photo) |
| People who want ephemerality | Share without building a permanent “post history” | Notes expire after seven days and can be deleted by the author |
| Markers / demo audience | Quick, reliable way to test the full feature set | Test account below; demo notes appear if there are no real posts nearby |

### Personas

**Alex (21) — shy contributor**  
**Goal:** Leave a kind note or share a small moment without making it “a post” on their own profile.  
**Frustration with alternatives:** Social media feels performative; messaging a stranger directly can feel awkward; posting publicly invites judgment.  
**Why Zanzo:** It’s anonymous for readers, tied to real places, and expires—so sharing feels lightweight, local, and temporary.

**Sam (24) — quiet browser**  
**Goal:** Feel a little less alone on familiar walks—see what others noticed nearby without signing up or joining another feed.  
**Frustration with alternatives:** Campus groups and social apps feel loud and public; they do not want another account or notification stream just to peek at local moments.  
**Why Zanzo:** Open the map, grant location once, and browse pins within walking distance. No profile required; demo notes appear if the area is quiet, so the map still feels alive.

### Why choose Zanzo over alternatives?

Compared to posting on Instagram/TikTok or a public campus group, Zanzo is designed to be quieter and more grounded. Notes are pinned to real locations and only readable nearby, so the experience feels like discovering moments in your surroundings rather than broadcasting to an audience. The short format and seven-day expiry keep it light and low-stakes, and anonymous browsing means you can explore without having to create a profile.

---

## Technical details

### Test account (for markers)

| Field | Value |
|-------|--------|
| Email | testing@testing.mq.edu.au |
| Password | testing |

This account can be used to create, edit (within 30 minutes), and delete notes during marking. Marker can also choose to make their own account.

**Password reset and verification emails** come from Firebase (`noreply@…firebaseapp.com`). If nothing appears in the inbox within a few minutes, check **Spam** or **Promotions** (common for university and Gmail inboxes).

### Prerequisites

- Flutter SDK (Dart SDK `^3.11.0`) — see `pubspec.yaml`
- Firebase project configured via `flutterfire configure` (generated `lib/firebase_options.dart`)
- **Internet connection** — required for Firebase (Auth, Firestore, Storage) and for **map tiles** (OpenStreetMap / CARTO basemaps are fetched online; only a small on-device tile cache helps on repeat views, not full offline maps)
- Android emulator and/or Chrome for testing

### Run the app

```bash
flutter pub get
flutter run
```

Example device targets:

```bash
flutter run -d chrome
flutter run -d emulator-5554
```

### Run tests

```bash
flutter test
```

All tests should pass before submission. Coverage includes:

- **Unit tests:** `GeoUtils`, `Post`, `PendingPost`, `AppSettings` (`resolveUseDarkMap`), `OfflinePostQueue` (`listForUser`), `PostsRepository` (edit window, nearby filter, `watchNearbyPosts`, `watchUserPosts`), `PostSyncService`, `AuthService`, `userFacingErrorMessage`
- **Widget tests:** `SignInSheet` (mode toggle, validation, password visibility, forgot password), `CreateNoteScreen` (auth gate, validation, character counter), `MyNotesScreen` (auth gate, list, delete confirm/cancel/optimistic remove), `HomeScreen` (location/offline blockers, demo notes tap, nearby count), `NavShell` (tab navigation), `SettingsScreen` (theme dropdown), `SplashScreen` (brand → app route)

### Git branches used

| Branch | Purpose |
|--------|---------|
| `feat/chrome-web-support` | Firebase web config, Chrome-safe map tiles, image upload/preview |
| `feat/unit-tests` | Unit tests for domain/repository/auth helpers |
| `feat/widget-tests` | Widget tests for sign-in, create, and my notes |
| `fix/auth-error-messages` | User-friendly Firebase and location error messages (merged to `main`) |
| `feat/auth-reset-verify` | Password reset email + email verification on sign-up and in Settings |
| `feat/offline-post-queue` | Signed-in offline compose + upload on reconnect; map/location blockers |

### Project structure

```
lib/
  main.dart                 # Firebase init, runs ZanzoApp
  firebase_options.dart     # Generated Firebase config
  src/
    app/                    # MaterialApp, routes, theme binding
    features/
      auth/data/            # AuthService (email sign-in, register, sign-out)
      posts/
        data/               # PostsRepository, OfflinePostQueue, PostSyncService
        domain/             # Post, PendingPost models
    screens/                # UI: splash, nav shell, map, my notes, create, settings, auth sheet
    shared/                 # connectivity, errors, location, geo, map tiles, settings
    theme/                  # ZanzoTheme (Material 3)
```

Architecture: a simple feature-based structure with a repository + domain model for posts, shared services for location/geo utilities, and UI screens composed under a bottom navigation shell.

### Firebase / backend

| Service | Use in Zanzo |
|---------|----------------|
| Firebase Auth | Email/password sign-up, sign-in, sign-out |
| Cloud Firestore | `posts` collection — note content, coordinates, expiry, soft-delete |
| Firebase Storage | `post_media/{uid}/{postId}.jpg` for note photos |

Firestore rules live in `firestore.rules` and are designed for public read of non-deleted notes and author-only write access (edit window enforced server-side).

Photo uploads use `storage.rules` under `post_media/{uid}/{postId}.jpg`. Before marking, ensure in the Firebase Console:

1. **Authentication** → Email/Password sign-in is enabled.
2. **Firestore** → Rules tab matches `firestore.rules` → **Publish**.
3. **Storage** → bucket is created → Rules tab matches `storage.rules` → **Publish**.

From the repo root (with Firebase CLI logged in):

```bash
firebase deploy --only firestore
firebase deploy --only storage
```

### Create and read (for markers)

| Area | Behaviour |
|------|-----------|
| **Create validation** | Non-empty note text; max **100** characters (`maxLength` + `firestore.rules`); optional location label capped in rules; sign-in required. |
| **Create feedback** | Loading state on submit (**Dropping…**); success snackbar online; offline snackbar when queued; friendly errors via `userFacingErrorMessage`. |
| **Read — map** | `PostsRepository.watchNearbyPosts()` — live pin updates when posts change (last 7 days, non-deleted, within radius after client filter). |
| **Read — My Notes** | `PostsRepository.watchUserPosts()` — list refreshes without manual reload; 1-second countdown UI for expiry. |
| **Demo data** | If no real notes are nearby, sample pins appear so read/create flows are still demonstrable. |

**Quick check — real-time create/read (~30 s):** Sign in → **Create** → drop a short note → open **My Notes** (note appears in the list) → **Map** (pin appears within a moment; tap to read). No manual refresh required for the list; map also has **Refresh** for a new GPS fix.

### Offline, sync, and efficiency

| Topic | Behaviour |
|-------|-----------|
| **Internet** | Required for Firebase and for **map tiles** (online basemap; limited tile cache only on repeat views). |
| **Map while offline** | Full-screen “You are offline” — other people’s notes are not loaded. |
| **Post while offline** | **Signed-in only.** Note + GPS saved in a local queue (`SharedPreferences` + optional photo file). **My Notes** shows “Waiting to upload”. |
| **Back online** | `PostSyncService` uploads the queue to Firestore/Storage, shows success or retry snackbars, and **refreshes the map** automatically. |
| **Firestore cache** | On Android, `persistenceEnabled: true` in `main.dart` — may help brief read resilience; writes still use the offline queue. |
| **Nearby query** | Loads up to **50** recent posts (last 7 days, not deleted), filters within ~100 m on device (no geo index — appropriate for campus-scale use). |
| **Map live sync** | Firestore `snapshots()` on the map tab; pins update when data changes. Manual **Refresh** and post-sync still re-read GPS and rebind the stream. |

**Marker demo — offline upload (~1 min, optional):** Sign in → enable airplane mode → **Create** → drop a short note → **My Notes** (pending) → disable airplane mode → snackbar “uploaded” → **Map** shows your pin (auto-refresh).

### Device compatibility

| Platform | Status | Notes |
|----------|--------|--------|
| Android emulator | Tested (primary target) | Location + camera/gallery + map browsing + CRUD on notes |
| Chrome (web) | Tested | Firebase web configured; map tiles use network provider (no on-disk cache); location + gallery upload; camera hidden on web. Developed on branch `feat/chrome-web-support`. |
| iOS | Not tested | iOS setup not validated for this submission |

If a platform behaves differently, it will be documented here so markers can reproduce the expected behaviour.

---

## Information for markers

### Quick demo path (~2 minutes)

1. Launch app → splash → **Map** tab.  
2. Grant location → view nearby notes (or demo notes if none exist).  
3. Tap a pin → read note content (and photo, if attached).  
4. **Create** tab → sign in with test account → drop a short note (watch **Dropping…**, then success snackbar; optional photo).  
5. **My notes** → note should appear in the live list → **Edit** (if within 30 min) or **Delete** (not available on “Waiting to upload” rows).  
6. **Map** → confirm pin appears (live stream) → tap to read.  
7. **Settings** → theme / pin customisation → **Sign out**.

Optional: [offline queue](#offline-sync-and-efficiency) · [create/read detail](#create-and-read-for-markers)

### Known limitations / future work

- **Password reset** — “Forgot password?” on the sign-in sheet sends a Firebase reset email. Check **Spam** if it does not arrive in the inbox.
- **Email verification** — sent automatically on sign-up; unverified users can resend from **Settings**. Check **Spam** for the verification link.
- Nearby search uses a simple “fetch then filter by distance” approach rather than geo-indexing (keeps the data model simple).
- **Map tab** shows a full-screen message when offline or when location is unavailable; browsing others’ notes needs network. **Create** (while signed in) can queue a note offline; **My Notes** shows “Waiting to upload” until sync. After adding `connectivity_plus`, use a full app restart (`flutter run`), not hot reload, so the native plugin registers.

### Git history

Development was done incrementally with regular commits and descriptive messages. See **Git branches used** under [Run tests](#run-tests).

### Submission

- **GitHub username:** beluga
- **GitHub Classroom repo:** https://github.com/MQ-COMP3130/mobile-application-development-project-50-beluga-mq
- **APK (course app store):** http://3.104.146.108/app/6a0edec6112a5a5a3901e28a — upload **`app-release-v2.apk`** (or replace the listing) after building locally.
- **Release build V2 (local):** version `2.0.0+2`. Includes offline post queue, optimistic edit/delete, responsive nav (Chrome wide layout), Google Fonts, expanded tests, and related polish. Rebuild with:

```bash
flutter build apk --release
```

Outputs:

- `build/app/outputs/flutter-apk/app-release.apk` (default name)
- Copy for submission: `releases/app-release-v2.apk` (see build script below)

```bash
flutter build apk --release
# PowerShell:
New-Item -ItemType Directory -Force releases | Out-Null
Copy-Item build/app/outputs/flutter-apk/app-release.apk releases/app-release-v2.apk
```

### Authors

- Jun Hoe Kok — 48529133

---
