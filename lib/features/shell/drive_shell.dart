import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/drive_file.dart';
import '../../core/models/drive_folder.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/drive_theme.dart';
import '../files/files_tab.dart';
import '../home/home_tab.dart';
import '../offline/offline_tab.dart';
import '../preview/file_preview_screen.dart';
import '../search/search_delegate.dart';
import '../starred/starred_tab.dart';
import '../widgets/file_actions_sheet.dart';
import 'new_item_sheet.dart';

class DriveShell extends ConsumerStatefulWidget {
  final AppBackend? backend;
  final List<DriveFile>? testFiles;
  final List<DriveFolder>? testFolders;
  final VoidCallback? onCameraTap;
  final void Function(NewItemOption)? onNewItemTap;

  const DriveShell({
    super.key,
    this.backend,
    this.testFiles,
    this.testFolders,
    this.onCameraTap,
    this.onNewItemTap,
  });

  factory DriveShell.forTest({
    List<DriveFile> files = const [],
    List<DriveFolder> folders = const [],
  }) {
    return DriveShell(testFiles: files, testFolders: folders);
  }

  @override
  ConsumerState<DriveShell> createState() => _DriveShellState();
}

class _DriveShellState extends ConsumerState<DriveShell>
    with WidgetsBindingObserver {
  static const _mediaExportChannel =
      MethodChannel('com.telegramdrive.telegram_drive/media_export');

  int _selectedTab = 0;
  int? _activeFolderChatId;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _userName;
  String? _userHandle;
  String? _avatarPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.backend != null) {
      Future.microtask(() {
        _syncAll(showFeedback: false);
        _loadProfile();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshOfflineState();
    }
  }

  Future<void> _refreshOfflineState() async {
    final backend = widget.backend;
    if (backend == null) return;
    await backend.driveRepository.verifyOfflineFiles();
    if (mounted) {
      ref.read(driveRefreshTickProvider.notifier).state++;
    }
  }

  Future<void> _loadProfile() async {
    final backend = widget.backend;
    if (backend == null) return;
    try {
      final me = await backend.tdlib.send({'@type': 'getMe'});
      final first = (me['first_name'] as String?) ?? '';
      final last = (me['last_name'] as String?) ?? '';
      final fullName = '$first $last'.trim();
      final usernames = me['usernames'] as Map<String, dynamic>?;
      final handle = usernames?['editable_username'] as String?;
      final phone = me['phone_number'] as String?;
      final photo = me['profile_photo'] as Map<String, dynamic>?;
      final small = photo?['small'] as Map<String, dynamic>?;
      final smallId = (small?['id'] as num?)?.toInt();
      String? localPhoto = (small?['local'] as Map<String, dynamic>?)?['path'] as String?;

      if ((localPhoto == null || localPhoto.isEmpty) && smallId != null) {
        final dl = await backend.tdlib.send({
          '@type': 'downloadFile',
          'file_id': smallId,
          'priority': 16,
          'offset': 0,
          'limit': 0,
          'synchronous': true,
        });
        localPhoto = (dl['local'] as Map<String, dynamic>?)?['path'] as String?;
      }

      if (mounted) {
        setState(() {
          _userName = fullName.isNotEmpty ? fullName : 'Akun Telegram';
          _userHandle = handle != null && handle.isNotEmpty
              ? '@$handle'
              : (phone != null && phone.isNotEmpty ? '+$phone' : null);
          if (localPhoto != null && localPhoto.isNotEmpty && File(localPhoto).existsSync()) {
            _avatarPath = localPhoto;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _showProfileSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: DriveTheme.primaryBlue,
                backgroundImage:
                    _avatarPath != null ? FileImage(File(_avatarPath!)) : null,
                child: _avatarPath == null
                    ? const Icon(Icons.person, color: Colors.white, size: 32)
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                _userName ?? 'Akun Telegram',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              if (_userHandle != null) ...[
                const SizedBox(height: 4),
                Text(
                  _userHandle!,
                  style: const TextStyle(color: DriveTheme.textSecondary),
                ),
              ],
              const SizedBox(height: 16),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.sync),
                title: const Text('Sinkronkan sekarang'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _syncAll();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: DriveTheme.pdfRed),
                title: const Text(
                  'Keluar dari Akun',
                  style: TextStyle(color: DriveTheme.pdfRed),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _confirmLogout();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _syncAll({bool showFeedback = true}) async {
    final backend = widget.backend;
    if (backend == null) return;
    if (showFeedback) _showMessage('Menyinkronkan dengan Telegram...');
    try {
      await backend.driveRepository.syncSavedMessagesAndChannels();
      await backend.driveRepository.verifyOfflineFiles();
      if (mounted) {
        ref.read(driveRefreshTickProvider.notifier).state++;
        if (showFeedback) {
          final folders = await backend.db.getFolders();
          final files = await backend.db.getSuggestedFiles(limit: 500);
          _showMessage(
            'Sinkronisasi selesai (${folders.length} folder, ${files.length} file)',
          );
        }
      }
    } catch (e) {
      _showMessage('Gagal sinkronisasi: $e');
    }
  }

  Future<int?> _resolveTargetChatId(List<DriveFolder> folders) async {
    if (_selectedTab == 3 && _activeFolderChatId != null) {
      return _activeFolderChatId;
    }
    if (folders.isNotEmpty) {
      final saved = folders.where((f) => f.isSavedMessages).toList();
      return (saved.isNotEmpty ? saved.first : folders.first).chatId;
    }
    final backend = widget.backend;
    if (backend == null) return null;
    await backend.driveRepository.syncSavedMessagesAndChannels();
    final refreshed = await backend.db.getFolders();
    if (mounted) ref.read(driveRefreshTickProvider.notifier).state++;
    if (refreshed.isEmpty) return null;
    final saved = refreshed.where((f) => f.isSavedMessages).toList();
    return (saved.isNotEmpty ? saved.first : refreshed.first).chatId;
  }

  Future<String> _createExactStagingPath(String fileName) async {
    final tmpDir = await getTemporaryDirectory();
    final batchDir = Directory(
      p.join(tmpDir.path, 'upload_${DateTime.now().millisecondsSinceEpoch}'),
    );
    await batchDir.create(recursive: true);
    final baseName = p.basename(fileName).trim();
    return p.join(batchDir.path, baseName.isEmpty ? 'file' : baseName);
  }

  Future<String> _copyToAppCache(String sourcePath, String fileName) async {
    final destPath = await _createExactStagingPath(fileName);
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  Future<void> _handleCameraUpload(List<DriveFolder> folders) async {
    if (widget.onCameraTap != null) {
      widget.onCameraTap!();
      return;
    }
    final backend = widget.backend;
    if (backend == null) return;

    try {
      final photo = await ImagePicker().pickImage(source: ImageSource.camera);
      if (photo == null) return;
      final chatId = await _resolveTargetChatId(folders);
      if (chatId == null) {
        _showMessage('Gagal menemukan Pesan Tersimpan di akun Telegram');
        return;
      }
      _showMessage('Mengupload foto...');
      final cachedPath = await _copyToAppCache(photo.path, photo.name);
      await backend.driveRepository.uploadFile(chatId, cachedPath);
      await Future.delayed(const Duration(seconds: 2));
      await _syncAll(showFeedback: false);
      _showMessage('Foto berhasil dikirim ke Telegram');
    } catch (e) {
      _showMessage('Gagal upload foto: $e');
    }
  }

  Future<void> _handleNewItem(
    NewItemOption option,
    List<DriveFolder> folders,
  ) async {
    if (widget.onNewItemTap != null) {
      widget.onNewItemTap!(option);
      return;
    }
    final backend = widget.backend;
    if (backend == null) return;

    try {
      switch (option) {
        case NewItemOption.createFolder:
          final title = await _askTextDialog('Buat Folder Baru', 'Nama folder');
          if (title != null && title.trim().isNotEmpty) {
            _showMessage('Membuat channel folder di Telegram...');
            await backend.driveRepository.createFolder(title);
            await _syncAll(showFeedback: false);
            _showMessage('Folder "${title.trim()}" dibuat di Telegram');
          }
          break;
        case NewItemOption.uploadFile:
          final res = await FilePicker.platform.pickFiles(withData: true);
          final picked = res?.files.singleOrNull;
          if (picked == null) return;
          final destPath = await _createExactStagingPath(picked.name);
          if (picked.bytes != null) {
            await File(destPath).writeAsBytes(picked.bytes!, flush: true);
          } else if (picked.path != null && File(picked.path!).existsSync()) {
            await File(picked.path!).copy(destPath);
          } else {
            _showMessage('File tidak dapat dibaca oleh aplikasi');
            return;
          }
          final chatId = await _resolveTargetChatId(folders);
          if (chatId == null) {
            _showMessage('Gagal menemukan Pesan Tersimpan di akun Telegram');
            return;
          }
          _showMessage('Mengupload file ke Telegram...');
          await backend.driveRepository.uploadFile(chatId, destPath);
          await Future.delayed(const Duration(seconds: 2));
          await _syncAll(showFeedback: false);
          _showMessage('File berhasil dikirim ke Telegram');
          break;
        case NewItemOption.uploadMedia:
          final media = await ImagePicker().pickMedia();
          if (media == null) return;
          final chatId = await _resolveTargetChatId(folders);
          if (chatId == null) {
            _showMessage('Gagal menemukan Pesan Tersimpan di akun Telegram');
            return;
          }
          _showMessage('Mengupload media ke Telegram...');
          final cachedPath = await _copyToAppCache(media.path, media.name);
          await backend.driveRepository.uploadFile(chatId, cachedPath);
          await Future.delayed(const Duration(seconds: 2));
          await _syncAll(showFeedback: false);
          _showMessage('Media berhasil dikirim ke Telegram');
          break;
      }
    } catch (e) {
      _showMessage('Gagal memproses: $e');
    }
  }

  void _openPreview(DriveFile file) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FilePreviewScreen(file: file, backend: widget.backend),
      ),
    );
  }

  Future<void> _handleFileAction(DriveFile file, FileAction action) async {
    final backend = widget.backend;
    if (backend == null) return;

    try {
      switch (action) {
        case FileAction.open:
          if (!mounted) return;
          _openPreview(file);
          break;
        case FileAction.downloadOffline:
          _showMessage('Mengunduh ${file.displayName}...');
          await backend.driveRepository.downloadFile(file);
          ref.read(driveRefreshTickProvider.notifier).state++;
          break;
        case FileAction.removeOffline:
          await backend.driveRepository.removeOffline(file);
          ref.read(driveRefreshTickProvider.notifier).state++;
          _showMessage('Dihapus dari penyimpanan offline');
          break;
        case FileAction.saveToGallery:
          _showMessage('Menyiapkan ${file.displayName} untuk Galeri...');
          final galleryPath = await backend.driveRepository.ensureLocalFile(file);
          ref.read(driveRefreshTickProvider.notifier).state++;
          await _mediaExportChannel.invokeMethod('saveToGallery', {
            'path': galleryPath,
            'fileName': file.displayName,
            'mimeType': file.mimeType ??
                (file.type == DriveFileType.video
                    ? 'video/mp4'
                    : 'image/jpeg'),
          });
          _showMessage('${file.displayName} disimpan ke Galeri');
          break;
        case FileAction.saveToDownloads:
          _showMessage('Mengunduh ${file.displayName} ke Unduhan...');
          final dlPath = await backend.driveRepository.ensureLocalFile(file);
          ref.read(driveRefreshTickProvider.notifier).state++;
          await _mediaExportChannel.invokeMethod('saveToDownloads', {
            'path': dlPath,
            'fileName': file.displayName,
            'mimeType': file.mimeType ?? 'application/octet-stream',
          });
          _showMessage('${file.displayName} disimpan ke folder Unduhan');
          break;
        case FileAction.toggleStar:
          await backend.driveRepository.toggleStar(file);
          ref.read(driveRefreshTickProvider.notifier).state++;
          break;
        case FileAction.share:
          final path = file.localPath;
          if (path != null && path.isNotEmpty) {
            await SharePlus.instance.share(ShareParams(files: [XFile(path)]));
          } else {
            await backend.driveRepository.downloadFile(file);
            _showMessage('Mengunduh file terlebih dahulu agar bisa dibagikan...');
          }
          break;
        case FileAction.rename:
          final next = await _askTextDialog('Ganti Nama File', file.displayName);
          if (next != null && next.trim().isNotEmpty) {
            await backend.driveRepository.renameFile(file, next);
            ref.read(driveRefreshTickProvider.notifier).state++;
          }
          break;
        case FileAction.move:
          final allFolders = await backend.db.getFolders();
          final targets =
              allFolders.where((f) => f.chatId != file.chatId).toList();
          if (targets.isEmpty) {
            _showMessage('Buat folder lain terlebih dahulu di tab File');
            break;
          }
          if (!mounted) break;
          final picked = await showDialog<DriveFolder>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: const Text('Pindahkan ke folder'),
              children: targets
                  .map(
                    (folder) => SimpleDialogOption(
                      onPressed: () => Navigator.of(ctx).pop(folder),
                      child: Row(
                        children: [
                          Icon(
                            folder.isSavedMessages
                                ? Icons.bookmark
                                : Icons.folder,
                            color: DriveTheme.folderGray,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              folder.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          );
          if (picked != null) {
            _showMessage('Memindahkan ke ${picked.title}...');
            await backend.driveRepository.moveFile(file, picked.chatId);
            await Future.delayed(const Duration(seconds: 2));
            await _syncAll(showFeedback: false);
            _showMessage('File dipindahkan ke ${picked.title}');
          }
          break;
        case FileAction.delete:
          await backend.driveRepository.deleteFile(file);
          ref.read(driveRefreshTickProvider.notifier).state++;
          _showMessage('File dihapus');
          break;
      }
    } catch (e) {
      _showMessage('Gagal: $e');
    }
  }

  Future<void> _showStorageDialog() async {
    final backend = widget.backend;
    if (backend == null) return;
    final offlineFiles = await backend.db.getOfflineFiles();
    final totalBytes = offlineFiles.fold<int>(0, (sum, f) => sum + f.sizeBytes);
    final mb = (totalBytes / (1024 * 1024)).toStringAsFixed(2);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Penyimpanan & Cache'),
        content: Text(
          'File tersimpan offline: ${offlineFiles.length} file\n'
          'Total ukuran cache: $mb MB',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
          if (offlineFiles.isNotEmpty)
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await backend.driveRepository.clearLocalCache();
                ref.read(driveRefreshTickProvider.notifier).state++;
                _showMessage('Cache lokal berhasil dibersihkan');
              },
              child: const Text('Bersihkan Cache'),
            ),
        ],
      ),
    );
  }

  Future<void> _showSettingsDialog() async {
    final backend = widget.backend;
    final creds = await backend?.credsStore.loadCredentials();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pengaturan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('API ID: ${creds?.apiId ?? "-"}'),
            const SizedBox(height: 8),
            const Text('Sumber Folder: Pesan Tersimpan & Channel Pribadi'),
            const SizedBox(height: 8),
            const Text('Penyimpanan Sesi: Terenkripsi Lokal (TDLib)'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final backend = widget.backend;
    if (backend == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Sesi Telegram dan kredensial API lokal akan dihapus dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await backend.authRepository.logout();
    }
  }

  Future<String?> _askTextDialog(String title, String hint) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final files = widget.testFiles ??
        ref.watch(driveFilesProvider).valueOrNull ??
        const <DriveFile>[];
    final folders = widget.testFolders ??
        ref.watch(driveFoldersProvider).valueOrNull ??
        const <DriveFolder>[];
    final activities = widget.backend != null
        ? (ref.watch(driveActivitiesProvider).valueOrNull ??
            const <ActivityEvent>[])
        : const <ActivityEvent>[];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: DriveTheme.surfaceWhite,
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Telegram Direktori',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.sync),
                title: const Text('Sinkronkan sekarang'),
                onTap: () {
                  Navigator.of(context).pop();
                  _syncAll();
                },
              ),
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: const Text('Penyimpanan & Cache'),
                onTap: () {
                  Navigator.of(context).pop();
                  _showStorageDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Pengaturan'),
                onTap: () {
                  Navigator.of(context).pop();
                  _showSettingsDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Keluar'),
                onTap: () {
                  Navigator.of(context).pop();
                  _confirmLogout();
                },
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: GestureDetector(
                onTap: () {
                  showSearch(
                    context: context,
                    delegate: DriveSearchDelegate(files: files),
                  );
                },
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: DriveTheme.searchPillColor,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.menu,
                          color: DriveTheme.textPrimary,
                        ),
                        onPressed: () =>
                            _scaffoldKey.currentState?.openDrawer(),
                      ),
                      const Expanded(
                        child: Text(
                          'Cari di Drive',
                          style: TextStyle(
                            fontSize: 16,
                            color: DriveTheme.textSecondary,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: _showProfileSheet,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: DriveTheme.primaryBlue,
                            backgroundImage: _avatarPath != null
                                ? FileImage(File(_avatarPath!))
                                : null,
                            child: _avatarPath == null
                                ? const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 18,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedTab,
                children: [
                  HomeTab(
                    files: files,
                    activities: activities,
                    onFileAction: _handleFileAction,
                    onOpenFile: _openPreview,
                  ),
                  StarredTab(
                    files: files.where((f) => f.isStarred).toList(),
                    onFileAction: _handleFileAction,
                    onOpenFile: _openPreview,
                  ),
                  OfflineTab.forTest(
                    files: files
                        .where((f) => f.transferStatus != TransferStatus.none)
                        .toList(),
                    onRetry: (f) => widget.backend?.driveRepository.downloadFile(f),
                    onFileAction: _handleFileAction,
                    onOpenFile: _openPreview,
                  ),
                  FilesTab(
                    folders: folders,
                    files: files,
                    onFileAction: _handleFileAction,
                    onOpenFile: _openPreview,
                    onActiveFolderChanged: (chatId) =>
                        setState(() => _activeFolderChatId = chatId),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'camera_fab',
            shape: const CircleBorder(),
            backgroundColor: DriveTheme.cameraFabColor,
            foregroundColor: DriveTheme.textPrimary,
            elevation: 3,
            onPressed: () => _handleCameraUpload(folders),
            child: const Icon(Icons.photo_camera_outlined),
          ),
          const SizedBox(height: 14),
          FloatingActionButton.extended(
            heroTag: 'new_fab',
            backgroundColor: DriveTheme.newFabColor,
            foregroundColor: DriveTheme.textPrimary,
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onPressed: () async {
              final opt = await NewItemSheet.show(context);
              if (opt != null) await _handleNewItem(opt, folders);
            },
            icon: const Icon(Icons.add),
            label: const Text(
              'Baru',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (idx) {
          setState(() => _selectedTab = idx);
          if (idx == 2) {
            _refreshOfflineState();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_outline),
            selectedIcon: Icon(Icons.star),
            label: 'Berbintang',
          ),
          NavigationDestination(
            icon: Icon(Icons.offline_pin_outlined),
            selectedIcon: Icon(Icons.offline_pin),
            label: 'Offline',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'File',
          ),
        ],
      ),
    );
  }
}
