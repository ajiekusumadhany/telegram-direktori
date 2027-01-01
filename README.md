<div align="center">
  <img src="banner-github.png" alt="Telegram Drive Banner" width="100%" />
  <br /><br />
  <img src="logo.png" alt="Telegram Drive Logo" width="84" />
  <h1>Telegram Drive</h1>
  <p>
    <strong>Turn your own Telegram account into an unlimited, private Material 3 cloud drive.</strong>
  </p>
  <p>
    Inspired by <a href="https://github.com/caamer20/Telegram-Drive">caamer20/Telegram-Drive</a> — built natively for mobile with <strong>Flutter</strong> &amp; <strong>TDLib</strong>.
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Telegram-TDLib-26A5E4?logo=telegram&logoColor=white" alt="TDLib" />
    <img src="https://img.shields.io/badge/Design-Material%203-4285F4" alt="Material 3" />
    <img src="https://img.shields.io/badge/Backend-Zero%20Server-0F9D58" alt="Zero Server" />
  </p>
</div>

---

## Why Telegram Drive?

Most cloud storage apps charge monthly subscriptions or store your files on third-party servers. **Telegram Drive** connects your phone **directly to Telegram's servers** using your own `api_id` and `api_hash`—giving you a clean, Google Drive-inspired mobile experience on top of your *Saved Messages* and private channels.

- **Zero Central Servers:** Your files, session, and credentials stay strictly between your device and Telegram.
- **Bring Your Own Account:** Anyone can clone or install the app and sign in with their own Telegram credentials from `my.telegram.org`.
- **Familiar Material 3 UI:** Built to feel instantly intuitive—search pill bar, `Suggested` & `Activity` feeds, list/grid views, colored file-type badges, and quick Camera / `+ New` actions.

---

## Features

| Area | What You Get |
| :--- | :--- |
| **Home (`Suggested` & `Activity`)** | Quick access to recently opened/uploaded files plus a local chronological activity feed, with a **List / Grid** view toggle. |
| **Starred** | Bookmark important files locally for instant one-tap access. |
| **Offline & Transfers** | Download files to device storage for offline access, monitor transfer progress, and retry failed transfers cleanly. |
| **Files** | Browse **Saved Messages** (personal root) and your private Telegram channels as 1-level Drive folders. Create new private-channel folders directly from `+ New`. |
| **Smart Content Filtering** | Automatically indexes documents, photos, videos, and audio while filtering out text chats, stickers, and voice notes. |
| **Quick Capture & Upload** | Green circular **Camera** FAB for instant photo uploads and **`+ New`** pill FAB for folders, documents, and media. |
| **File Actions** | Preview locally, download for offline use, star/unstar, rename locally, share via native Android Share Sheet, or delete. |

---

## Architecture & Security

```text
Flutter UI (Material 3 + Riverpod)
   ├── SecureCredsStore (flutter_secure_storage)  ──▶ Stores api_id, api_hash & DB key
   ├── DriveDatabase (SQLite / sqflite)           ──▶ Local file index, stars, renames & activity
   └── TdlibFfiClient (Dart FFI Isolate)          ──▶ Direct MTProto connection via libtdjson.so
```

- **Encrypted Credentials:** `api_id`, `api_hash`, and the local TDLib database encryption key are stored in OS-backed secure storage (`flutter_secure_storage`), never in plaintext or in git.
- **Non-Blocking Sync:** TDLib runs in a dedicated Dart isolate; re-syncing from Telegram preserves your local stars, custom titles, and offline paths.

---

## Getting Started

### 1. Get Your Telegram API Keys
1. Visit **[my.telegram.org](https://my.telegram.org)** and sign in with your phone number.
2. Open **API development tools** and create an application.
3. Copy your **`api_id`** and **`api_hash`**.
   > **Security note:** Never commit your `api_id` or `api_hash` to GitHub. You enter them inside the app's onboarding screen on first launch.

### 2. Clone & Install Dependencies
```bash
git clone https://github.com/ajiekusumadhany/telegram-direktori.git
cd telegram-direktori
flutter pub get
```

### 3. Run Tests
```bash
flutter test
```

### 4. Add TDLib Native Library (Android)
Download or build `libtdjson.so` for Android ABIs (`arm64-v8a`, `armeabi-v7a`, `x86_64`) and place them in:
```text
android/app/src/main/jniLibs/
├── arm64-v8a/libtdjson.so
├── armeabi-v7a/libtdjson.so
└── x86_64/libtdjson.so
```

### 5. Run on Your Phone
```bash
flutter run
```

---

## Project Structure

```text
lib/
├── core/
│   ├── models/          # DriveFile, DriveFolder, ActivityEvent
│   ├── storage/         # SecureCredsStore (flutter_secure_storage)
│   └── theme/           # Material 3 DriveTheme tokens
├── data/
│   ├── local/           # SQLite DriveDatabase
│   ├── repositories/    # AuthRepository & DriveRepository
│   └── tdlib/           # TdlibClient, TdlibFfiClient, TelegramMessageMapper
└── features/
    ├── auth/            # Onboarding (api_id, api_hash, phone, OTP, 2FA)
    ├── files/           # Saved Messages & private channel folders
    ├── home/            # Suggested & Activity tabs + list/grid toggle
    ├── offline/         # Offline files & transfer status
    ├── preview/         # Local file preview screen
    ├── search/          # DriveSearchDelegate
    ├── shell/           # DriveShell, search pill, drawer, dual FABs
    ├── starred/         # Starred files tab
    └── widgets/         # FileListTile, FileGridCard, FileActionsSheet
```

---

## Contributing

Contributions, issues, and feature requests are welcome! Feel free to fork the repository and open a Pull Request.

1. Fork the project
2. Create your feature branch (`git checkout -b feat/amazing-feature`)
3. Run `flutter test` to ensure all tests pass
4. Commit and push your changes, then open a Pull Request
