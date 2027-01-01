# Telegram Drive Mobile Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an open-source, Material 3 Google Drive-style mobile app in Flutter + TDLib that lets any user connect their own Telegram account (*Saved Messages* and private channels) as a private cloud drive.

**Architecture:** Clean modular Flutter architecture with an abstract `TdlibClient` interface (implemented via TDLib FFI isolate for runtime and faked in unit/widget tests), a local SQLite (`sqflite`) metadata cache for instant listing/starring/activity/offline tracking, OS-backed `flutter_secure_storage` for `api_id`/`api_hash`/DB encryption keys, and a Material 3 UI shell matching the reference screenshot (`Home`, `Starred`, `Offline`, `Files`, top pill search bar, dual Camera + `+ New` FABs).

**Tech Stack:** Flutter (Dart), Material 3, Riverpod (`flutter_riverpod`), TDLib (`tdlib` FFI / prebuilt Android `.so`), `sqflite`, `flutter_secure_storage`, `image_picker`, `file_picker`, `share_plus`, `open_filex` / `video_player` / `pdfx`.

**Spec:** [2027-01-01-telegram-drive-mobile-design.md](file:///d:/workspace-nera/app/telegram-direktori/docs/superpowers/specs/2027-01-01-telegram-drive-mobile-design.md)

## Global Constraints

- Platform & Stack: Flutter (Dart) + TDLib; v1 targets Android-first while keeping Dart code cross-platform-ready.
- Direct Client-to-Telegram: Users authenticate with their own `api_id`, `api_hash`, phone number, OTP, and optional 2FA; zero central backend server.
- Security: Never commit `api_id` or `api_hash` secrets; store credentials and TDLib DB encryption key in `flutter_secure_storage`.
- UI Fidelity: Material 3 Google Drive layout — top pill search bar (drawer + search + avatar), `Suggested`/`Activity` tabs, list/grid toggle, colored file-type icons, subtitle metadata, 3-dot overflow menu, green circular Camera FAB + rounded-pill `+ New` FAB, and 4-tab bottom navigation (`Home`, `Starred`, `Offline`, `Files`).
- Folder Model (v1): Flat 1-level folders (*Saved Messages* + linked/created private channels); metadata (*Starred*, *Activity*, local renames) persisted locally.
- Content Filter: Surface documents, videos, audio, and photos only; exclude stickers, voice notes, text-only messages, and service messages.
- Transfers (v1): Foreground resumable transfers via TDLib file queue; Android Share Sheet via 3-dot **Share** action.

## Review Focus

- **Non-file chat clutter in Saved Messages:** Text-only chats, stickers, voice notes, and service messages must be excluded by `TelegramMessageMapper` while documents, photos, videos, and audio are mapped cleanly.
- **Invalid credentials or auth errors:** Non-numeric `api_id`, empty `api_hash`, or bad OTP/2FA must show inline validation/error states without crashing or wiping entered credentials.
- **Re-sync preserving local metadata:** Upserting an already-indexed `(chatId, messageId)` from Telegram must preserve local `isStarred`, `customTitle`, and `localPath` instead of overwriting them.
- **Missing cached file or failed transfer on Offline tab:** If a downloaded file is removed from disk or a transfer fails, the `Offline` tab must surface a clean retry/re-download state without throwing.
- **Long filenames & empty states:** Filenames exceeding screen width must truncate with ellipsis (`TextOverflow.ellipsis`) without layout overflow, and empty `Suggested`, `Starred`, `Offline`, and `Files` tabs must render clear empty states.

---

### Task 1: Project Scaffolding, Dependencies & Material 3 Theme

**Files:**
- Create: `pubspec.yaml`
- Create: `.gitignore`
- Create: `README.md`
- Create: `lib/core/theme/drive_theme.dart`
- Create: `lib/main.dart`
- Create: `lib/app.dart`
- Test: `test/core/theme/drive_theme_test.dart`

**Interfaces:**
- Produces: `DriveTheme.light()` returning `ThemeData` (Material 3, Google Drive-inspired surface/primary/FAB tokens), `TelegramDriveApp` widget in `lib/app.dart`.

- [ ] **Step 1: Verify Flutter & Android toolchain availability**

Run: `flutter doctor -v`
Expected: Flutter SDK and Android toolchain reported (if missing on host, install Flutter SDK & Android SDK/Java before running `flutter test` / `flutter build`).

- [ ] **Step 2: Initialize Flutter project and `.gitignore` / `pubspec.yaml`**

Run: `flutter create --org com.telegramdrive --platforms=android,ios .`
Configure `pubspec.yaml` with dependencies: `flutter_riverpod`, `sqflite`, `path`, `flutter_secure_storage`, `file_picker`, `image_picker`, `share_plus`, `video_player`, `pdfx`, `intl`, `ffi`, and dev dependencies `flutter_test`, `sqflite_common_ffi`, `mocktail`. Add `.env*`, `*.jks`, `*.keystore`, `android/key.properties`, and TDLib runtime DB artifacts to `.gitignore`. Add contributor setup & `my.telegram.org` instructions to `README.md`.

- [ ] **Step 3: Write the failing theme test**

```dart
// test/core/theme/drive_theme_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/theme/drive_theme.dart';

void main() {
  test('DriveTheme.light uses Material 3 and Drive palette tokens', () {
    final theme = DriveTheme.light();
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(DriveTheme.cameraFabColor, const Color(0xFFA8DAB5));
    expect(DriveTheme.searchPillColor, const Color(0xFFEFF3F8));
    expect(DriveTheme.navIndicatorColor, const Color(0xFFC2E7FF));
  });
}
```

- [ ] **Step 4: Run test to verify it fails**

Run: `flutter test test/core/theme/drive_theme_test.dart`
Expected: FAIL because `lib/core/theme/drive_theme.dart` does not exist yet.

- [ ] **Step 5: Implement `DriveTheme` in `lib/core/theme/drive_theme.dart` and wire `lib/app.dart` + `lib/main.dart`**

Define `DriveTheme.light()` with `useMaterial3: true`, surface `#FFFFFF`, search pill `#EFF3F8`, nav indicator `#C2E7FF`, green camera FAB `#A8DAB5`, and file-type icon color constants (`docsBlue`, `slidesAmber`, `sheetsGreen`, `pdfRed`, `mediaPurple`).

- [ ] **Step 6: Run test to verify it passes**

Run: `flutter test test/core/theme/drive_theme_test.dart`
Expected: PASS

- [ ] **Step 7: Commit**

```bash
git init
git add .
git commit -m "chore: scaffold Flutter project with Material 3 Drive theme"
```

---

### Task 2: Domain Models & Secure Credentials Store

**Files:**
- Create: `lib/core/models/drive_file.dart`
- Create: `lib/core/models/drive_folder.dart`
- Create: `lib/core/storage/secure_creds_store.dart`
- Test: `test/core/storage/secure_creds_store_test.dart`

**Interfaces:**
- Produces:
  - `enum DriveFileType { doc, slide, sheet, pdf, image, video, audio, other }`
  - `enum TransferStatus { none, queued, downloading, uploading, completed, failed }`
  - `class DriveFile` (fields: `chatId`, `messageId`, `tdFileId`, `name`, `customTitle`, `mimeType`, `type`, `sizeBytes`, `createdAt`, `lastOpenedAt`, `isStarred`, `localPath`, `transferStatus`, `transferProgress`)
  - `class DriveFolder` (fields: `chatId`, `title`, `isSavedMessages`, `itemCount`, `updatedAt`)
  - `class ActivityEvent` (fields: `id`, `chatId`, `messageId`, `fileName`, `action`, `timestamp`)
  - `class TelegramCredentials` (`apiId`, `apiHash`)
  - `abstract class SecureCredsStore` with `Future<TelegramCredentials?> loadCredentials()`, `Future<void> saveCredentials(TelegramCredentials creds)`, `Future<String> getOrCreateDbKey()`, `Future<void> clearAll()`.

- [ ] **Step 1: Write the failing test**

```dart
// test/core/storage/secure_creds_store_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/storage/secure_creds_store.dart';

void main() {
  test('SecureCredsStore persists credentials and generates stable DB key', () async {
    final store = InMemorySecureCredsStore();
    expect(await store.loadCredentials(), isNull);

    await store.saveCredentials(const TelegramCredentials(apiId: 12345, apiHash: 'abc123'));
    final loaded = await store.loadCredentials();
    expect(loaded?.apiId, 12345);
    expect(loaded?.apiHash, 'abc123');

    final key1 = await store.getOrCreateDbKey();
    final key2 = await store.getOrCreateDbKey();
    expect(key1, isNotEmpty);
    expect(key1, key2);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/core/storage/secure_creds_store_test.dart`
Expected: FAIL because models and `SecureCredsStore` do not exist.

- [ ] **Step 3: Implement `drive_file.dart`, `drive_folder.dart`, and `secure_creds_store.dart`**

Implement immutable model classes with `copyWith`, helper `DriveFileType.fromMimeAndName(String? mime, String name)`, `FlutterSecureCredsStore` backed by `FlutterSecureStorage`, and `InMemorySecureCredsStore` for tests.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/core/storage/secure_creds_store_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/core/models/ lib/core/storage/ test/core/storage/
git commit -m "feat: add Drive domain models and secure credentials store"
```

---

### Task 3: Local SQLite Metadata Cache (`DriveDatabase`)

**Files:**
- Create: `lib/data/local/drive_database.dart`
- Test: `test/data/local/drive_database_test.dart`

**Interfaces:**
- Consumes: `DriveFile`, `DriveFolder`, `ActivityEvent`
- Produces:
  - `class DriveDatabase` with:
    - `static Future<DriveDatabase> open({required String path, bool inMemory = false})`
    - `Future<void> upsertFolder(DriveFolder folder)`
    - `Future<List<DriveFolder>> getFolders()`
    - `Future<void> upsertFilesPreservingLocal(List<DriveFile> files)`
    - `Future<List<DriveFile>> getFilesInFolder(int chatId)`
    - `Future<List<DriveFile>> getSuggestedFiles({int limit = 30})`
    - `Future<List<DriveFile>> getStarredFiles()`
    - `Future<List<DriveFile>> getOfflineFiles()`
    - `Future<List<DriveFile>> searchLocalFiles(String query)`
    - `Future<void> setStarred(int chatId, int messageId, bool starred)`
    - `Future<void> renameLocal(int chatId, int messageId, String newTitle)`
    - `Future<void> updateLocalPath(int chatId, int messageId, String? localPath, TransferStatus status)`
    - `Future<void> deleteFile(int chatId, int messageId)`
    - `Future<void> logActivity(ActivityEvent event)`
    - `Future<List<ActivityEvent>> getRecentActivity({int limit = 50})`

- [ ] **Step 1: Write the failing test (including Review Focus: re-sync preserves local metadata)**

```dart
// test/data/local/drive_database_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/data/local/drive_database.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('upsertFilesPreservingLocal keeps isStarred, customTitle, and localPath on re-sync', () async {
    final db = await DriveDatabase.open(path: inMemoryDatabasePath, inMemory: true);
    final initial = DriveFile(
      chatId: 100,
      messageId: 1,
      tdFileId: 50,
      name: 'Q4 Proposal.pdf',
      mimeType: 'application/pdf',
      type: DriveFileType.pdf,
      sizeBytes: 1024,
      createdAt: DateTime(2026, 10, 31),
    );
    await db.upsertFilesPreservingLocal([initial]);
    await db.setStarred(100, 1, true);
    await db.renameLocal(100, 1, 'Q4 Final.pdf');
    await db.updateLocalPath(100, 1, '/tmp/q4.pdf', TransferStatus.completed);

    // Re-sync from Telegram with updated tdFileId
    await db.upsertFilesPreservingLocal([initial.copyWith(tdFileId: 99)]);

    final rows = await db.getFilesInFolder(100);
    expect(rows, hasLength(1));
    expect(rows.first.tdFileId, 99);
    expect(rows.first.isStarred, isTrue);
    expect(rows.first.customTitle, 'Q4 Final.pdf');
    expect(rows.first.localPath, '/tmp/q4.pdf');
    await db.close();
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/data/local/drive_database_test.dart`
Expected: FAIL because `DriveDatabase` does not exist yet.

- [ ] **Step 3: Implement `DriveDatabase` in `lib/data/local/drive_database.dart`**

Create SQLite tables `folders`, `files` (primary key `(chat_id, message_id)`), and `activity`. Implement `upsertFilesPreservingLocal` using a transaction that reads existing `is_starred`, `custom_title`, `local_path`, `last_opened_at` before replacing remote fields.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/data/local/drive_database_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/data/local/ test/data/local/
git commit -m "feat: add SQLite DriveDatabase preserving local stars and renames on sync"
```

---

### Task 4: TDLib Client Abstraction, Message Filter Mapper & FFI Bridge

**Files:**
- Create: `lib/data/tdlib/tdlib_client.dart`
- Create: `lib/data/tdlib/tdlib_ffi_client.dart`
- Create: `lib/data/tdlib/telegram_message_mapper.dart`
- Test: `test/data/tdlib/telegram_message_mapper_test.dart`

**Interfaces:**
- Consumes: `DriveFile`, `DriveFolder`, `TelegramCredentials`
- Produces:
  - `abstract class TdlibClient` with `Stream<Map<String, dynamic>> get updates`, `Future<void> start(TelegramCredentials creds, String dbDir, String encryptionKey)`, `Future<Map<String, dynamic>> send(Map<String, dynamic> request)`, `Future<void> dispose()`.
  - `class TdlibFfiClient implements TdlibClient` (loads `libtdjson.so` via `dart:ffi` in a background isolate).
  - `class TelegramMessageMapper` with `static DriveFile? mapMessage(Map<String, dynamic> tdMessage)` (returns `null` for text-only, stickers, voice notes, and service messages; maps `messageDocument`, `messagePhoto`, `messageVideo`, `messageAudio` to `DriveFile`).

- [ ] **Step 1: Write the failing test (Review Focus: non-file chat clutter filtering)**

```dart
// test/data/tdlib/telegram_message_mapper_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/data/tdlib/telegram_message_mapper.dart';

void main() {
  test('filters out text, sticker, and voice note messages', () {
    expect(TelegramMessageMapper.mapMessage({'id': 1, 'chat_id': 10, 'date': 1700000000, 'content': {'@type': 'messageText'}}), isNull);
    expect(TelegramMessageMapper.mapMessage({'id': 2, 'chat_id': 10, 'date': 1700000000, 'content': {'@type': 'messageSticker'}}), isNull);
    expect(TelegramMessageMapper.mapMessage({'id': 3, 'chat_id': 10, 'date': 1700000000, 'content': {'@type': 'messageVoiceNote'}}), isNull);
  });

  test('maps messageDocument to DriveFile with inferred DriveFileType', () {
    final file = TelegramMessageMapper.mapMessage({
      'id': 4,
      'chat_id': 10,
      'date': 1700000000,
      'content': {
        '@type': 'messageDocument',
        'document': {
          'file_name': 'Monthly Revenue.xlsx',
          'mime_type': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          'document': {'id': 77, 'size': 20480, 'local': {'is_downloading_completed': false, 'path': ''}},
        },
      },
    });
    expect(file, isNotNull);
    expect(file!.name, 'Monthly Revenue.xlsx');
    expect(file.type, DriveFileType.sheet);
    expect(file.tdFileId, 77);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/data/tdlib/telegram_message_mapper_test.dart`
Expected: FAIL because `telegram_message_mapper.dart` does not exist.

- [ ] **Step 3: Implement `tdlib_client.dart`, `telegram_message_mapper.dart`, and `tdlib_ffi_client.dart`**

Implement `TelegramMessageMapper.mapMessage` handling `messageDocument`, `messagePhoto` (picking highest-res `sizes.last.photo`), `messageVideo`, and `messageAudio`. Implement `TdlibFfiClient` wrapping `td_create_client_id`, `td_send`, and `td_receive` in a dedicated `Isolate`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/data/tdlib/telegram_message_mapper_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/data/tdlib/ test/data/tdlib/
git commit -m "feat: add TDLib client abstraction, FFI bridge, and message filter mapper"
```

---

### Task 5: Auth & Drive Repositories

**Files:**
- Create: `lib/data/repositories/auth_repository.dart`
- Create: `lib/data/repositories/drive_repository.dart`
- Test: `test/data/repositories/drive_repository_test.dart`

**Interfaces:**
- Consumes: `TdlibClient`, `DriveDatabase`, `SecureCredsStore`, `TelegramMessageMapper`
- Produces:
  - `enum AuthStep { needsApiCredentials, needsPhone, needsCode, needsPassword, ready }`
  - `class AuthRepository` (`Stream<AuthStep> get authState`, `Future<void> submitApiCredentials(int apiId, String apiHash)`, `Future<void> submitPhone(String phone)`, `Future<void> submitCode(String code)`, `Future<void> submitPassword(String password)`, `Future<void> logout()`)
  - `class DriveRepository` (`Future<void> syncSavedMessagesAndChannels()`, `Future<List<DriveFile>> search(String query)`, `Future<void> createFolder(String title)`, `Future<void> uploadFile(int chatId, String localPath)`, `Future<void> downloadFile(DriveFile file)`, `Future<void> toggleStar(DriveFile file)`, `Future<void> renameFile(DriveFile file, String newName)`, `Future<void> deleteFile(DriveFile file)`, `Future<List<DriveFile>> verifyOfflineFiles()`)

- [ ] **Step 1: Write the failing test (Review Focus: missing local file on Offline tab + sync/star/upload)**

```dart
// test/data/repositories/drive_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/data/local/drive_database.dart';
import 'package:telegram_drive/data/repositories/drive_repository.dart';
import 'package:telegram_drive/data/tdlib/tdlib_client.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('verifyOfflineFiles marks missing disk file as TransferStatus.none', () async {
    final db = await DriveDatabase.open(path: inMemoryDatabasePath, inMemory: true);
    final repo = DriveRepository(tdlib: FakeTdlibClient(), db: db, fileExists: (_) async => false);
    await db.upsertFilesPreservingLocal([
      DriveFile(
        chatId: 1,
        messageId: 10,
        tdFileId: 5,
        name: 'missing.pdf',
        type: DriveFileType.pdf,
        sizeBytes: 100,
        createdAt: DateTime(2026, 11, 1),
        localPath: '/nonexistent/missing.pdf',
        transferStatus: TransferStatus.completed,
      ),
    ]);

    final offline = await repo.verifyOfflineFiles();
    expect(offline, isEmpty);
    final all = await db.getFilesInFolder(1);
    expect(all.first.localPath, isNull);
    expect(all.first.transferStatus, TransferStatus.none);
    await db.close();
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/data/repositories/drive_repository_test.dart`
Expected: FAIL because `auth_repository.dart` and `drive_repository.dart` do not exist.

- [ ] **Step 3: Implement `AuthRepository` and `DriveRepository`**

Map TDLib `updateAuthorizationState` events to `AuthStep`, handle TDLib `updateFile` progress streams into `DriveDatabase` and Riverpod state, and implement `createFolder` via `createNewSupergroupChat` (private channel) + `uploadFile` via `sendMessage` with `inputMessageDocument`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/data/repositories/drive_repository_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/data/repositories/ test/data/repositories/
git commit -m "feat: add AuthRepository and DriveRepository with TDLib sync and offline verification"
```

---

### Task 6: Onboarding & Telegram Auth Screen

**Files:**
- Create: `lib/features/auth/auth_screen.dart`
- Test: `test/features/auth/auth_screen_test.dart`

**Interfaces:**
- Consumes: `AuthRepository`, `AuthStep`
- Produces: `AuthScreen` widget handling `needsApiCredentials`, `needsPhone`, `needsCode`, and `needsPassword` steps.

- [ ] **Step 1: Write the failing test (Review Focus: invalid `api_id` / empty `api_hash` validation)**

```dart
// test/features/auth/auth_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/features/auth/auth_screen.dart';

void main() {
  testWidgets('shows validation error for non-numeric api_id or empty api_hash', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AuthScreen.forTest()));
    await tester.enterText(find.byKey(const Key('api_id_field')), 'abc');
    await tester.enterText(find.byKey(const Key('api_hash_field')), '');
    await tester.tap(find.byKey(const Key('submit_creds_button')));
    await tester.pump();

    expect(find.text('API ID must be a valid number'), findsOneWidget);
    expect(find.text('API Hash is required'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/auth/auth_screen_test.dart`
Expected: FAIL because `auth_screen.dart` does not exist.

- [ ] **Step 3: Implement `AuthScreen` in `lib/features/auth/auth_screen.dart`**

Build Material 3 step-based auth UI with clear `my.telegram.org` instructions, inline validation for `api_id` / `api_hash`, phone input, OTP code input, 2FA password input, and non-destructive error banner.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/features/auth/auth_screen_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/features/auth/ test/features/auth/
git commit -m "feat: add Material 3 Telegram onboarding and auth screen"
```

---

### Task 7: Material 3 Drive Shell, File Rows & Dual FABs

**Files:**
- Create: `lib/features/widgets/file_list_tile.dart`
- Create: `lib/features/widgets/file_grid_card.dart`
- Create: `lib/features/widgets/file_actions_sheet.dart`
- Create: `lib/features/shell/new_item_sheet.dart`
- Create: `lib/features/shell/drive_shell.dart`
- Test: `test/features/shell/drive_shell_test.dart`

**Interfaces:**
- Consumes: `DriveFile`, `DriveTheme`, `DriveRepository`
- Produces: `DriveShell` (top pill search bar with drawer + avatar, 4-tab `NavigationBar` for `Home`, `Starred`, `Offline`, `Files`, green circular Camera FAB + `+ New` extended FAB), `FileListTile`, `FileGridCard`, `FileActionsSheet`, `NewItemSheet`.

- [ ] **Step 1: Write the failing test (Review Focus: 4-tab layout, dual FABs, and long filename ellipsis)**

```dart
// test/features/shell/drive_shell_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/theme/drive_theme.dart';
import 'package:telegram_drive/features/shell/drive_shell.dart';

void main() {
  testWidgets('renders Search in Drive pill, 4 bottom tabs, and Camera + New FABs', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: DriveTheme.light(), home: DriveShell.forTest()));

    expect(find.text('Search in Drive'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Starred'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/shell/drive_shell_test.dart`
Expected: FAIL because `drive_shell.dart` does not exist.

- [ ] **Step 3: Implement `FileListTile`, `FileGridCard`, `FileActionsSheet`, `NewItemSheet`, and `DriveShell`**

Match the reference screenshot layout: pill search bar (`Search in Drive`) with hamburger drawer icon and circular user avatar; `FileListTile` with colored square/rounded type icon, single-line `TextOverflow.ellipsis` title, subtitle (`You uploaded · <date>` or star/offline indicator), and 3-dot overflow button; dual FAB column (`FloatingActionButton` green `#A8DAB5` camera button above `FloatingActionButton.extended` `+ New` button).

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/features/shell/drive_shell_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/features/widgets/ lib/features/shell/ test/features/shell/
git commit -m "feat: add Material 3 Drive shell, file rows, and dual Camera/+New FABs"
```

---

### Task 8: Feature Tabs (`Home`, `Starred`, `Offline`, `Files`), Search & Media Preview

**Files:**
- Create: `lib/features/home/home_tab.dart`
- Create: `lib/features/starred/starred_tab.dart`
- Create: `lib/features/offline/offline_tab.dart`
- Create: `lib/features/files/files_tab.dart`
- Create: `lib/features/search/search_delegate.dart`
- Create: `lib/features/preview/file_preview_screen.dart`
- Modify: `lib/features/shell/drive_shell.dart`
- Test: `test/features/offline/offline_tab_test.dart`

**Interfaces:**
- Consumes: `DriveRepository`, `FileListTile`, `FileGridCard`, `FileActionsSheet`
- Produces: `HomeTab` (`Suggested` & `Activity` sub-tabs + list/grid toggle), `StarredTab`, `OfflineTab` (active transfers + offline files), `FilesTab` (Saved Messages + private channels + folder drill-down), `DriveSearchDelegate`, `FilePreviewScreen` (image, PDF, video/audio).

- [ ] **Step 1: Write the failing test (Review Focus: failed transfer retry & empty state on Offline tab)**

```dart
// test/features/offline/offline_tab_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/features/offline/offline_tab.dart';

void main() {
  testWidgets('OfflineTab shows empty state and retry button for failed transfers', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: OfflineTab.forTest(files: []))));
    expect(find.text('No offline files yet'), findsOneWidget);

    final failed = DriveFile(
      chatId: 1,
      messageId: 2,
      tdFileId: 9,
      name: 'Report.pdf',
      type: DriveFileType.pdf,
      sizeBytes: 500,
      createdAt: DateTime(2026, 11, 1),
      transferStatus: TransferStatus.failed,
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: OfflineTab.forTest(files: [failed]))));
    expect(find.text('Report.pdf'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/features/offline/offline_tab_test.dart`
Expected: FAIL because `offline_tab.dart` does not exist.

- [ ] **Step 3: Implement `HomeTab`, `StarredTab`, `OfflineTab`, `FilesTab`, `DriveSearchDelegate`, `FilePreviewScreen` and wire into `DriveShell`**

Wire `Suggested` / `Activity` TabBar in `HomeTab` with the blue underline indicator from the reference screenshot, list/grid toggle, `StarredTab`, `OfflineTab` with progress bars and retry action, `FilesTab` with *Saved Messages* + linked/created private channels, `DriveSearchDelegate` combining local + TDLib search, and `FilePreviewScreen` for images, PDFs (`pdfx`), and video/audio (`video_player`).

- [ ] **Step 4: Run all tests to verify everything passes**

Run: `flutter test`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/ test/features/
git commit -m "feat: implement Home, Starred, Offline, Files tabs, search, and media preview"
```
