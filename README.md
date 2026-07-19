# WhatStatus

A WhatsApp-status browser/saver built in Flutter, styled after WhatsApp's own
colors and Pinterest's browsing/long-press interaction.

## Why this is more than a "read a folder" app

WhatsApp status files live in a folder Android treats as *another app's*
storage, and Android's rules for reading that folder changed twice:

| Android version | API level | What actually works |
|---|---|---|
| 9 and below | ≤ 28 | Classic `READ_EXTERNAL_STORAGE` runtime permission, then read the file path directly. |
| 10 | 29 | Scoped storage exists but `requestLegacyExternalStorage="true"` in the manifest opts back into the old direct-path behavior. |
| 11 – 12 | 30 – 32 | Scoped storage is enforced, no opt-out. Direct path access to WhatsApp's folder is blocked. **Storage Access Framework (SAF)** is required: the user picks the folder once via the system picker, we get a persistable `content://` grant. |
| 13+ | 33+ | Same SAF requirement, plus `READ_EXTERNAL_STORAGE` is replaced by granular `READ_MEDIA_IMAGES` / `READ_MEDIA_VIDEO`. |

Two important consequences baked into the design:

- **We do not request `MANAGE_EXTERNAL_STORAGE`.** It would technically work,
  but Play Store policy rejects "All Files Access" for status-saver apps
  when SAF can do the same job — and it can.
- The app has **two read strategies behind one interface**
  (`StatusRepository`), selected once at startup based on `Build.VERSION.SDK_INT`.
  Nothing above the repository layer (use cases, providers, UI) knows or
  cares which one is active.
- **SAF access on Android 11+ is implemented via a small custom platform
  channel** (`android/app/.../MainActivity.kt` + `lib/core/platform/saf_channel.dart`),
  not a third-party package. The original build used `shared_storage`, but
  it's discontinued and repeatedly broke on current AGP/Gradle (namespace
  requirements, manifest `package` attribute, JVM target mismatches). The
  channel implements exactly four operations - open the folder picker,
  check a persisted grant, list files in a granted tree, read a file's
  bytes - which is all this app needs, and it has no external dependency
  to go stale.

## Architecture (Clean Architecture, kept flat on purpose)

```
lib/
  core/           # Cross-cutting: theme, constants, permission/version helpers
  domain/         # Pure Dart: entities, repository interface, use cases
  data/           # Repository implementation + the two datasources (legacy/SAF)
  presentation/   # Screens, widgets, simple ChangeNotifier state
```

Rules followed:

- **Dependency Inversion**: `presentation` and `domain` never import
  anything from `data`. They depend on `StatusRepository` (an abstract
  class), not `StatusRepositoryImpl`.
- **Single Responsibility**: each use case (`GetStatuses`, `SaveStatus`,
  `ShareStatus`) does exactly one thing. `StatusAccessService` owns
  permission logic; `StatusRepositoryImpl` owns *what* to read, not *how to
  get permission* to read it.
- **No DI framework.** `app.dart` is a plain composition root — a handful
  of `new`s wiring things together. `get_it`/`injectable` would be pure
  overhead at this size; add one only if the object graph actually grows.
- **State management is just `ChangeNotifier` + `provider`.** No Bloc/Riverpod
  — nothing here needs their extra machinery.

## First-run flow

1. `OnboardingScreen` — 3-page guided intro (skip-able), matches the request
   for a guided tutorial before any permission prompt.
2. `PermissionScreen` — explains *exactly* what folder to pick before
   handing off to the OS. On Android 11+, this opens the SAF folder tree
   picker pointed conceptually at
   `Android/media/com.whatsapp/WhatsApp/Media/.Statuses`; on older Android
   it's a normal permission dialog.
3. `HomeScreen` — Pinterest-style masonry grid (`flutter_staggered_grid_view`).
   Tap → full-screen preview. Long-press → save/share bottom sheet.

Saved files land in **`/storage/emulated/0/Download/WhatStatus/`** for every
Android version, since that's a MediaStore-registered, user-visible location
regardless of scoped storage rules — visible from any file manager without
extra permissions.

## Setup

```bash
flutter create --org com.whatstatus --platforms=android .   # if starting from this skeleton
flutter pub get
flutter run
```

Minimum SDK: set `minSdkVersion 21` and `compileSdkVersion 34` in
`android/app/build.gradle` (standard for current Flutter).

## Integration notes

The one piece worth a dedicated widget test before shipping is
**SAF-backed image rendering** (`_SafImageProvider` in
`status_grid_tile.dart`) — it's a minimal custom `ImageProvider` for
`content://` uris, backed by `SafChannel.readFileBytes`. `ImageProvider`
internals are easy to get subtly wrong, so a test here pays for itself.

Everything else (permission branching, repository selection, use cases,
screens, the SAF platform channel itself) is plain Flutter/Dart/Kotlin.

## Testing the permission matrix

Because behavior genuinely differs by OS version, test on at minimum:
- One Android ≤ 9 device/emulator (legacy permission path)
- One Android 10 device/emulator (legacy path + `requestLegacyExternalStorage`)
- One Android 11–12 device/emulator (SAF path)
- One Android 13+ device/emulator (SAF path + granular media permissions)
