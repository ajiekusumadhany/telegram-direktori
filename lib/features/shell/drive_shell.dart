import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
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

class _DriveShellState extends ConsumerState<DriveShell> {
  int _selectedTab = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    if (widget.backend != null) {
      Future.microtask(_syncAll);
    }
  }

  Future<void> _syncAll() async {
    final backend = widget.backend;
    if (backend == null) return;
    try {
      await backend.driveRepository.syncSavedMessagesAndChannels();
      await backend.driveRepository.verifyOfflineFiles();
      if (mounted) {
        ref.read(driveRefreshTickProvider.notifier).state++;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal sinkronisasi: $e')),
        );
      }
    }
  }

  int? _defaultChatId(List<DriveFolder> folders) {
    if (folders.isEmpty) return null;
    final saved = folders.where((f) => f.isSavedMessages).toList();
    return (saved.isNotEmpty ? saved.first : folders.first).chatId;
  }

  Future<void> _handleCameraUpload(List<DriveFolder> folders) async {
    if (widget.onCameraTap != null) {
      widget.onCameraTap!();
      return;
    }
    final backend = widget.backend;
    final chatId = _defaultChatId(folders);
    if (backend == null || chatId == null) return;

    final photo = await ImagePicker().pickImage(source: ImageSource.camera);
    if (photo == null) return;
    await backend.driveRepository.uploadFile(chatId, photo.path);
    await _syncAll();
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

    switch (option) {
      case NewItemOption.createFolder:
        final title = await _askTextDialog('Buat Folder Baru', 'Nama folder');
        if (title != null && title.trim().isNotEmpty) {
          await backend.driveRepository.createFolder(title);
          await _syncAll();
        }
        break;
      case NewItemOption.uploadFile:
        final chatId = _defaultChatId(folders);
        if (chatId == null) return;
        final res = await FilePicker.platform.pickFiles();
        final path = res?.files.single.path;
        if (path != null) {
          await backend.driveRepository.uploadFile(chatId, path);
          await _syncAll();
        }
        break;
      case NewItemOption.uploadMedia:
        final chatId = _defaultChatId(folders);
        if (chatId == null) return;
        final media = await ImagePicker().pickMedia();
        if (media != null) {
          await backend.driveRepository.uploadFile(chatId, media.path);
          await _syncAll();
        }
        break;
    }
  }

  Future<void> _handleFileAction(DriveFile file, FileAction action) async {
    final backend = widget.backend;
    if (backend == null) return;

    switch (action) {
      case FileAction.open:
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => FilePreviewScreen(file: file)),
        );
        break;
      case FileAction.downloadOffline:
        await backend.driveRepository.downloadFile(file);
        ref.read(driveRefreshTickProvider.notifier).state++;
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
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Mengunduh file terlebih dahulu agar bisa dibagikan...'),
              ),
            );
          }
        }
        break;
      case FileAction.rename:
        final next = await _askTextDialog('Ganti Nama File', file.displayName);
        if (next != null && next.trim().isNotEmpty) {
          await backend.driveRepository.renameFile(file, next);
          ref.read(driveRefreshTickProvider.notifier).state++;
        }
        break;
      case FileAction.delete:
        await backend.driveRepository.deleteFile(file);
        ref.read(driveRefreshTickProvider.notifier).state++;
        break;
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
              const ListTile(
                leading: Icon(Icons.storage_outlined),
                title: Text('Penyimpanan & Cache'),
              ),
              const ListTile(
                leading: Icon(Icons.settings_outlined),
                title: Text('Pengaturan'),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Keluar'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await widget.backend?.authRepository.logout();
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
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: DriveTheme.primaryBlue,
                          child: Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 18,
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
                  ),
                  StarredTab(
                    files: files.where((f) => f.isStarred).toList(),
                    onFileAction: _handleFileAction,
                  ),
                  OfflineTab.forTest(
                    files: files
                        .where((f) => f.transferStatus != TransferStatus.none)
                        .toList(),
                    onRetry: (f) => widget.backend?.driveRepository.downloadFile(f),
                  ),
                  FilesTab(
                    folders: folders,
                    files: files,
                    onFileAction: _handleFileAction,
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
        onDestinationSelected: (idx) => setState(() => _selectedTab = idx),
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
