# ContentOS (PCOS) — Personal Content Operating System

A cross-platform Flutter app for content creators to plan, produce, and track content
across multiple social platforms from a single dashboard. Manage your content pipeline,
playlists, posting calendar, and performance analytics in one place — with built-in AI
assistance (Google Gemini) for generating scripts, titles, captions, tags, and thumbnail
concepts.

## What it does

- **Dashboard** — at-a-glance overview of your content pipeline and recent activity.
- **Content management** — track content items through their lifecycle (idea → script →
  produced → published), with notes, platform tagging, and status.
- **Platforms** — manage multiple content platforms/channels (e.g. YouTube, Instagram,
  etc.) and view platform-specific detail screens.
- **Playlists** — group and organize content into playlists/series, with sync support.
- **Calendar** — visual posting calendar for scheduling content.
- **Analytics** — charts and stats on content output and performance trends.
- **AI assistance (Gemini)** — generate scripts, bulk metadata (title/caption/tags/pinned
  comment), and thumbnail-prompt descriptions from your own Gemini API key.
- **Share-to-app** — receive shared links/text from other apps directly into ContentOS
  (via `receive_sharing_intent`).
- **CSV export** — export your content data.
- **Cloud sync** — Firebase Authentication (Google Sign-In) + Cloud Firestore for
  cross-device sync, with Firebase Storage for media.

## Tech stack

- **Framework:** Flutter (Dart), targeting Android, iOS, macOS, Web, Windows, and Linux
- **State/navigation:** `provider`, `go_router`
- **Backend:** Firebase (Auth, Cloud Firestore, Storage)
- **AI:** Google Generative AI SDK (Gemini 2.5 Flash for text/script/metadata, Gemini
  2.5 Flash Image for thumbnail generation)
- **UI:** Material 3, `google_fonts`, `fl_chart`, `flutter_staggered_animations`,
  `table_calendar`, `lucide_icons`

## Project structure

```
lib/
├── core/            # constants, theming, shared models, error handling, utils
├── data/            # repositories, Firestore service, persistence service
├── features/        # feature-scoped modules (auth, dashboard, content input)
├── router/          # go_router configuration
├── screens/         # top-level screens (dashboard, content, playlists, calendar, ...)
├── services/        # Gemini AI service, notifications, CSV export, share receiver
├── widgets/          # shared UI components
└── main.dart
```

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.2+ / Dart 3.2+)
- A [Firebase](https://firebase.google.com/) project (Auth + Firestore + Storage enabled)
- A [Google AI Studio](https://aistudio.google.com/) Gemini API key

### 1. Clone and install dependencies

```bash
git clone https://github.com/p1-patidar/content-operating-system.git
cd content-operating-system
flutter pub get
```

### 2. Configure Firebase

This repo ships with placeholder Firebase config files. Replace them with your own
project's config before running:

- `android/app/google-services.json.example` → download your real file from the
  Firebase console and save it as `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist.example` → save your real file as
  `ios/Runner/GoogleService-Info.plist`
- `macos/Runner/GoogleService-Info.plist.example` → save your real file as
  `macos/Runner/GoogleService-Info.plist`

Update `lib/firebase_options.dart` values (or supply them via `--dart-define`, see below)
and deploy your own `firestore.rules`.

### 3. Configure API keys (build-time, no secrets committed)

Keys are read via `String.fromEnvironment(...)`, so nothing is hardcoded in source. Copy
the example defines file and fill in your own values:

```bash
cp dart_defines.example.json dart_defines.json
# edit dart_defines.json with your real Firebase + Gemini keys
```

Then run/build with:

```bash
flutter run --dart-define-from-file=dart_defines.json
flutter build apk --dart-define-from-file=dart_defines.json
```

### 4. Run

```bash
flutter run
```

## Features at a glance

- Multi-platform content pipeline tracking
- AI-generated scripts, titles, captions, tags, and pinned comments
- AI thumbnail prompt generation with facial-likeness guidance from reference images
- Visual content calendar
- Analytics dashboard with charts
- Playlist/series organization with sync
- CSV export of content data
- Share-to-app intent receiver
- Google Sign-In + Firestore cloud sync

## Screenshots

_Add screenshots here (e.g. `docs/screenshots/dashboard.png`)._

## License

This project is provided as-is for portfolio/demonstration purposes.
