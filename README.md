# Telegram Drive Mobile

Open-source, Material 3 Google Drive-style mobile client powered by **Flutter** and **TDLib** — inspired by [caamer20/Telegram-Drive](https://github.com/caamer20/Telegram-Drive). Connect your own Telegram account (*Saved Messages* and private channels) as an unlimited personal cloud drive with zero central servers.

## Features
- **Material 3 Drive UI**: Search pill bar, `Suggested` / `Activity` tabs, list/grid view toggle, colored file-type icons, dual **Camera** + **`+ New`** FABs, and 4-tab navigation (**Home**, **Starred**, **Offline**, **Files**).
- **Direct Client-to-Telegram**: Authenticate with your own `api_id`, `api_hash`, phone number, OTP, and 2FA password. Credentials and DB encryption keys are stored locally in OS secure storage.
- **1-Level Folders**: Browse *Saved Messages* and private channels (create new private channels as folders or link existing ones).
- **Offline & Transfers**: Download files for offline access, track active transfers, and share via the native Android Share Sheet.

## Getting Started (For Contributors & Users)

1. **Get Telegram API credentials:**
   Sign in at [my.telegram.org](https://my.telegram.org) → **API development tools** → copy your `api_id` and `api_hash`.
   > Never commit your `api_id` or `api_hash` to GitHub. You enter them directly inside the app on first launch.

2. **Install dependencies & run tests:**
   ```bash
   flutter pub get
   flutter test
   ```

3. **TDLib Native Binary (Android):**
   Place prebuilt `libtdjson.so` binaries for `arm64-v8a` / `armeabi-v7a` / `x86_64` in `android/app/src/main/jniLibs/<abi>/libtdjson.so` before building a release APK.

4. **Build & run:**
   ```bash
   flutter run
   ```
