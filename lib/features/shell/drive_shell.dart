import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../../core/models/drive_folder.dart';
import '../../core/theme/drive_theme.dart';
import '../files/files_tab.dart';
import '../home/home_tab.dart';
import '../offline/offline_tab.dart';
import '../search/search_delegate.dart';
import '../starred/starred_tab.dart';
import 'new_item_sheet.dart';

class DriveShell extends StatefulWidget {
  final List<DriveFile>? testFiles;
  final List<DriveFolder>? testFolders;
  final VoidCallback? onCameraTap;
  final void Function(NewItemOption)? onNewItemTap;

  const DriveShell({
    super.key,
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
  State<DriveShell> createState() => _DriveShellState();
}

class _DriveShellState extends State<DriveShell> {
  int _selectedTab = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final files = widget.testFiles ?? const [];
    final folders = widget.testFolders ?? const [];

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
                      'Telegram Drive',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const Divider(),
              const ListTile(
                leading: Icon(Icons.storage_outlined),
                title: Text('Storage & Cache'),
              ),
              const ListTile(
                leading: Icon(Icons.settings_outlined),
                title: Text('Settings'),
              ),
              const ListTile(
                leading: Icon(Icons.logout),
                title: Text('Sign out'),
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
                          'Search in Drive',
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
                  HomeTab(files: files, activities: const []),
                  StarredTab(
                    files: files.where((f) => f.isStarred).toList(),
                  ),
                  OfflineTab.forTest(
                    files: files
                        .where((f) => f.transferStatus != TransferStatus.none)
                        .toList(),
                  ),
                  FilesTab(folders: folders, files: files),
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
            onPressed: widget.onCameraTap ?? () {},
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
              if (opt != null) widget.onNewItemTap?.call(opt);
            },
            icon: const Icon(Icons.add),
            label: const Text(
              'New',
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
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_outline),
            selectedIcon: Icon(Icons.star),
            label: 'Starred',
          ),
          NavigationDestination(
            icon: Icon(Icons.offline_pin_outlined),
            selectedIcon: Icon(Icons.offline_pin),
            label: 'Offline',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Files',
          ),
        ],
      ),
    );
  }
}
