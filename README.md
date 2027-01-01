<div align="center">
  <img src="banner-github.png" alt="Telegram Drive Banner" width="100%" />
  <br /><br />
  <img src="logo.png" alt="Telegram Drive Logo" width="84" />
  <h1>Telegram Drive</h1>
  <p>
    <strong>Jadikan akun Telegram Anda sebagai cloud drive pribadi bergaya Material 3 tanpa batas penyimpanan.</strong>
  </p>

  <p>
    <a href="https://github.com/ajiekusumadhany/telegram-direktori/actions/workflows/build-apk.yml"><img src="https://github.com/ajiekusumadhany/telegram-direktori/actions/workflows/build-apk.yml/badge.svg" alt="Build Android APK" /></a>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Telegram-TDLib-26A5E4?logo=telegram&logoColor=white" alt="TDLib" />
    <img src="https://img.shields.io/badge/Design-Material%203-4285F4" alt="Material 3" />
    <img src="https://img.shields.io/badge/Backend-Zero%20Server-0F9D58" alt="Zero Server" />
  </p>
</div>

---

## Mengapa Telegram Drive?

Kebanyakan layanan penyimpanan awan membutuhkan biaya langganan bulanan atau menyimpan file Anda di server pihak ketiga. **Telegram Drive** menghubungkan HP Anda **langsung ke server Telegram** menggunakan `api_id` dan `api_hash` milik Anda sendiri—menghadirkan tampilan mobile yang bersih ala Google Drive di atas *Saved Messages* dan *private channel* Telegram Anda.

- **Tanpa Server Pusat:** File, sesi login, dan kredensial hanya berada di perangkat Anda dan Telegram.
- **Pakai Akun Sendiri:** Siapa saja bisa meng-clone atau menginstal aplikasi ini dan login langsung dengan kredensial Telegram dari `my.telegram.org`.
- **UI Material 3 yang Familier:** Dilengkapi *search pill bar*, tab `Suggested` & `Activity`, tampilan List/Grid, ikon berwarna sesuai tipe file, serta tombol cepat **Camera** dan **`+ New`**.

---

## Fitur Utama

| Bagian | Kemampuan |
| :--- | :--- |
| **Home (`Suggested` & `Activity`)** | Akses cepat ke file yang baru dibuka atau diupload, plus riwayat aktivitas lokal beserta tombol ubah tampilan **List / Grid**. |
| **Starred** | Tandai file penting secara lokal agar mudah diakses kembali dalam satu ketukan. |
| **Offline & Transfers** | Unduh file ke penyimpanan HP untuk akses tanpa internet, pantau progres transfer, dan coba ulang transfer yang gagal. |
| **Files** | Jelajahi **Saved Messages** (root pribadi) dan *private channel* Telegram sebagai folder Drive 1-level. Buat folder channel baru langsung dari tombol `+ New`. |
| **Filter Konten Cerdas** | Mengindeks dokumen, foto, video, dan audio secara otomatis sambil menyaring chat teks biasa, stiker, dan voice note. |
| **Kamera & Upload Cepat** | FAB **Camera** hijau untuk langsung memotret & mengupload, serta FAB **`+ New`** untuk membuat folder, upload file, atau foto/video. |
| **Menu Aksi File** | Pratinjau file lokal, unduh untuk mode offline, tambah/hapus bintang, ganti nama lokal, bagikan lewat Android Share Sheet, atau hapus. |

---

## Arsitektur & Keamanan

```text
Flutter UI (Material 3 + Riverpod)
   ├── SecureCredsStore (flutter_secure_storage)  ──▶ Menyimpan api_id, api_hash & kunci DB
   ├── DriveDatabase (SQLite / sqflite)           ──▶ Indeks file lokal, bintang, rename & aktivitas
   └── TdlibFfiClient (Dart FFI Isolate)          ──▶ Koneksi MTProto langsung via libtdjson.so
```

- **Kredensial Terenkripsi:** `api_id`, `api_hash`, dan kunci enkripsi database TDLib disimpan di penyimpanan aman bawaan OS (`flutter_secure_storage`), tidak pernah disimpan dalam bentuk teks biasa atau di-commit ke Git.
- **Sinkronisasi Non-Blocking:** TDLib berjalan di Dart isolate terpisah; sinkronisasi ulang dari Telegram tetap mempertahankan status bintang, judul kustom, dan path offline lokal Anda.

---

## Download APK

File APK Android di-build dan dirilis otomatis melalui GitHub Actions pada setiap update di branch `main`:

- **Download Langsung (Tanpa Login GitHub):** Buka halaman **[GitHub Releases](https://github.com/ajiekusumadhany/telegram-direktori/releases/latest)** lalu unduh `app-release.apk`.
- **Via GitHub Actions:** Buka **[Build Android APK](https://github.com/ajiekusumadhany/telegram-direktori/actions/workflows/build-apk.yml)** → klik run terbaru → unduh artifact **`telegram-drive-apk`**.

---

## Memulai

### 1. Ambil API Key Telegram Anda
1. Buka **[my.telegram.org](https://my.telegram.org)** dan login menggunakan nomor Telegram Anda.
2. Masuk ke menu **API development tools** lalu buat aplikasi baru.
3. Salin **`api_id`** dan **`api_hash`** Anda.
   > **Catatan keamanan:** Jangan pernah meng-commit `api_id` atau `api_hash` ke GitHub. Kredensial ini dimasukkan langsung di layar onboarding aplikasi saat pertama kali dijalankan.

### 2. Clone & Install Dependensi
```bash
git clone https://github.com/ajiekusumadhany/telegram-direktori.git
cd telegram-direktori
flutter pub get
```

### 3. Jalankan Unit & Widget Test
```bash
flutter test
```

### 4. Tambahkan Library Native TDLib (Android)
Unduh atau kompilasi `libtdjson.so` untuk arsitektur Android (`arm64-v8a`, `armeabi-v7a`, `x86_64`) dan letakkan di:
```text
android/app/src/main/jniLibs/
├── arm64-v8a/libtdjson.so
├── armeabi-v7a/libtdjson.so
└── x86_64/libtdjson.so
```

### 5. Jalankan di HP
```bash
flutter run
```

---

## Struktur Proyek

```text
lib/
├── core/
│   ├── models/          # DriveFile, DriveFolder, ActivityEvent
│   ├── storage/         # SecureCredsStore (flutter_secure_storage)
│   └── theme/           # Token warna Material 3 DriveTheme
├── data/
│   ├── local/           # Database SQLite DriveDatabase
│   ├── repositories/    # AuthRepository & DriveRepository
│   └── tdlib/           # TdlibClient, TdlibFfiClient, TelegramMessageMapper
└── features/
    ├── auth/            # Onboarding (api_id, api_hash, nomor HP, OTP, 2FA)
    ├── files/           # Saved Messages & folder private channel
    ├── home/            # Tab Suggested & Activity + tombol List/Grid
    ├── offline/         # File offline & status transfer
    ├── preview/         # Layar pratinjau file lokal
    ├── search/          # DriveSearchDelegate
    ├── shell/           # DriveShell, search pill, drawer, dual FAB
    ├── starred/         # Tab file berbintang
    └── widgets/         # FileListTile, FileGridCard, FileActionsSheet
```

---

## Kontribusi

Kontribusi, laporan bug, dan permintaan fitur sangat terbuka! Silakan fork repositori ini dan ajukan Pull Request.

1. Fork proyek ini
2. Buat branch fitur baru (`git checkout -b feat/fitur-baru`)
3. Jalankan `flutter test` untuk memastikan semua test lulus
4. Commit dan push perubahan Anda, lalu buat Pull Request
