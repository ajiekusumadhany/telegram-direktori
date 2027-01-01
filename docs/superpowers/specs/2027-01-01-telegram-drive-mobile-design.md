# Design Spec: Telegram Drive Mobile (Flutter + TDLib)

**Date:** 2027-01-01
**Status:** Approved

## 1. Intent & Why

Build an open-source, mobile-native cloud storage app inspired by [caamer20/Telegram-Drive](https://github.com/caamer20/Telegram-Drive), designed to be published on GitHub so any user can connect their own Telegram account and use Telegram's unlimited storage (*Saved Messages* and private channels) through a familiar **Material 3 Google Drive-style mobile interface**.

## 2. Goals, Non-Goals, and Anti-Goals

### Goals
- **Direct Client-to-Telegram Architecture:** Users authenticate directly with Telegram using their own `api_id` and `api_hash` (from `my.telegram.org`), phone number, OTP, and optional 2FA password. No third-party server ever touches user credentials or files.
- **Faithful Material 3 Google Drive UI:** Match the user's reference design:
  - Top pill search bar with hamburger menu (navigation drawer), search input (`Search in Drive`), and user profile avatar.
  - `Home` screen with `Suggested` and `Activity` tabs, `Files` section header, and list/grid view toggle.
  - File rows with file-type-colored icons (Docs, Slides, Sheets, PDF, media, generic files), file title, metadata/activity subtitle (e.g., `You uploaded · Oct 31, 2022`), and 3-dot overflow menu.
  - Dual Floating Action Buttons: green circular **Camera** FAB above a rounded-pill **`+ New`** FAB.
  - 4-destination Bottom Navigation Bar: **Home**, **Starred**, **Offline**, **Files**.
- **Core Drive Capabilities on Mobile:**
  - Browse *Saved Messages* and private channels/folders (1-level folders in v1).
  - Upload files, photos/videos, and direct camera captures.
  - Download, preview, and stream media (images, video, audio, PDFs).
  - Search across Drive files, star/bookmark files, and view offline-cached files & active transfer progress.
- **Open-Source Readiness:** Clean repository structure, clear setup documentation, and reproducible TDLib integration for GitHub contributors.

### Non-Goals (v1)
- No central backend server, user accounts, or proprietary cloud sync.
- No in-app collaborative document/spreadsheet editing (viewing/previewing only).
- No desktop-specific features from `Telegram-Drive` such as the built-in VPN optimizer or local LLM REST API server.

### Anti-Goals
- Never commit or bundle private `api_id` / `api_hash` secrets in the repository.
- Never store Telegram session strings or encryption keys unencrypted.
- Never block the UI thread during uploads, downloads, or TDLib initialization.

## 3. Constraints
- **Platform & Stack:** Flutter (Dart) + TDLib (selected by user).
- **v1 Target Platform *(Our Call)*:** Android-first (current Windows environment has no macOS/Xcode tooling), while keeping Flutter code cross-platform-ready for iOS builds via CI later.
- **Environment Note:** Current development machine has `node`, `npm`, and `python` installed, while `flutter`, `java`, and `adb` are not yet on `PATH` and will need to be installed to build/run locally.
- **Telegram Platform Limits:** Standard Telegram file size limits apply (2 GB per file, 4 GB for Telegram Premium) and Telegram API rate limits must be respected.

## 4. Approaches Considered

1. **React Native (Expo + TypeScript) + GramJS**
   - *Pros:* Uses `node`/`npm` already installed; fast UI iteration; pure JS MTProto requires no native C++ compilation for contributors.
   - *Cons:* JS-based MTProto is less battle-tested for large-file streaming and background transfers on mobile.
2. **Flutter (Dart) + TDLib *(Selected)***
   - *Pros:* Native Material 3 support matches the Google Drive reference UI closely; official C++ TDLib provides reliable chunked upload/download, local caching, and media streaming across Android and iOS.
   - *Cons:* Requires Flutter SDK + Android SDK/NDK setup and prebuilt/compiled TDLib binaries.
3. **Kotlin + Jetpack Compose + TDLib**
   - *Pros:* 100% native Android Material 3.
   - *Cons:* Android-only; requires full Android Studio + JDK + NDK setup.

## 5. Proposed Design & Architecture

### 5.1 Authentication & Onboarding *(Our Call)*
- First launch checks for an existing encrypted session.
- If unauthenticated, a clean Material 3 setup flow guides the user to enter their `api_id`, `api_hash` (with a quick link/instructions for `my.telegram.org`), phone number, OTP code, and 2FA password if enabled.
- Credentials and TDLib encryption key are stored in OS-backed secure storage (`flutter_secure_storage`).

### 5.2 Telegram-to-Drive Mapping
- **Files Tab:** Flat 1-level folder structure in v1—displays *Saved Messages* as the default root/personal space plus private channels designated as Drive folders. Users can create a new folder (creates a private Telegram channel) or link/pin existing private channels.
- **Home Tab (`Suggested` / `Activity`):**
  - `Suggested`: Recently opened or uploaded files across Drive chats.
  - `Activity`: Chronological feed of recent actions (uploaded, starred, renamed, deleted) stored locally.
- **Starred Tab:** Files bookmarked by the user, persisted in the local metadata database so starring is instant.
- **Offline Tab:** Replaces `Shared`; displays files downloaded/cached to device storage (available offline) alongside active upload/download transfer progress.
- **Content Filtering *(Our Call)*:** Surfaces document, video, audio, and photo messages in *Saved Messages* and linked Drive channels; excludes stickers, voice notes, text-only messages, and service messages.
- **Search Bar:** Searches the local file metadata cache immediately and supplements with TDLib `searchChatMessages` across mapped Drive chats.

### 5.3 Actions & FABs
- **Camera FAB (Green Circle):** Launches camera capture; after capture, uploads the image (or scanned photo) to the active folder (defaulting to *Saved Messages*).
- **`+ New` FAB (Rounded Pill):** Opens a Material 3 modal bottom sheet with options: *Create Folder* (new private channel), *Upload File*, *Upload Photo/Video*.
- **3-Dot Overflow Menu per File:** Open/Preview, Download to device (for Offline tab), Star/Unstar, Share *(Our Call: uses Android native Share Sheet with the local/downloaded file)*, Rename (updates local metadata), Delete.

### 5.4 Data, Transfers & Media Layer
- **TDLib Service:** Runs TDLib in a background isolate/FFI binding, emitting auth state, chat/message updates, and file transfer progress streams.
- **Transfer Execution *(Our Call)*:** Foreground transfers using TDLib's resumable file queue for v1 (so interrupted transfers resume on next launch); Android Foreground Service for screen-off background transfers is deferred to v1.1.
- **Local Metadata Cache:** Stores indexed file records (message ID, chat ID, file name, MIME type, size, timestamps, starred flag, folder mapping, local cache path) for instant UI rendering and offline metadata browsing.
- **Media Streaming & Preview:** Uses TDLib's progressive file download (`downloadFile` with priority/offset) to stream video/audio and view images/PDFs without waiting for full download when possible.

## 6. Left to the Builder
- Specific Flutter state management library (e.g., Riverpod or Bloc).
- Exact TDLib Dart FFI package or prebuilt binary distribution strategy (e.g., bundling prebuilt `.so` / `.xcframework` or GitHub Actions build).
- Specific local database package (e.g., Drift/SQLite or Isar/Hive) and media/PDF viewer packages.
- Exact Material 3 color tokens, typography scale, and spacing matching the reference screenshot.
- Navigation drawer items (Settings, Storage/Cache usage, Account switch/Logout, About/GitHub).
