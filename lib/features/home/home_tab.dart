import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/models/drive_file.dart';
import '../../core/models/drive_folder.dart';
import '../../core/theme/drive_theme.dart';
import '../preview/file_preview_screen.dart';
import '../widgets/file_actions_sheet.dart';
import '../widgets/file_grid_card.dart';
import '../widgets/file_list_tile.dart';

class HomeTab extends StatefulWidget {
  final List<DriveFile> files;
  final List<ActivityEvent> activities;
  final void Function(DriveFile file, FileAction action)? onFileAction;
  final void Function(DriveFile file)? onOpenFile;

  const HomeTab({
    super.key,
    required this.files,
    required this.activities,
    this.onFileAction,
    this.onOpenFile,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isGrid = false;
  final Set<String> _dismissedKeys = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          labelColor: DriveTheme.primaryBlue,
          unselectedLabelColor: DriveTheme.textSecondary,
          indicatorColor: DriveTheme.primaryBlue,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Disarankan'),
            Tab(text: 'Aktivitas'),
          ],
        ),
        const Divider(),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildSuggestedView(),
              _buildActivityView(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestedView() {
    final visibleFiles = widget.files
        .where((f) => !_dismissedKeys.contains('${f.chatId}_${f.messageId}'))
        .toList();
    if (visibleFiles.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada file.\nKetuk + Baru atau Kamera untuk upload.',
          textAlign: TextAlign.center,
          style: TextStyle(color: DriveTheme.textSecondary),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'File',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: DriveTheme.textSecondary,
                ),
              ),
              IconButton(
                icon: Icon(
                  _isGrid ? Icons.view_list_outlined : Icons.grid_view_outlined,
                  size: 20,
                  color: DriveTheme.textPrimary,
                ),
                onPressed: () => setState(() => _isGrid = !_isGrid),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isGrid
              ? GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: visibleFiles.length,
                  itemBuilder: (ctx, i) {
                    final f = visibleFiles[i];
                    return FileGridCard(
                      file: f,
                      onTap: () => _openPreview(ctx, f),
                      onMoreTap: () => _openActions(ctx, f),
                    );
                  },
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 120),
                  itemCount: visibleFiles.length,
                  itemBuilder: (ctx, i) {
                    final f = visibleFiles[i];
                    return FileListTile(
                      file: f,
                      onTap: () => _openPreview(ctx, f),
                      onMoreTap: () => _openActions(ctx, f),
                      onDelete: () {
                        setState(
                          () => _dismissedKeys.add('${f.chatId}_${f.messageId}'),
                        );
                        widget.onFileAction?.call(f, FileAction.delete);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildActivityView() {
    if (widget.activities.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada aktivitas terbaru',
          style: TextStyle(color: DriveTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: widget.activities.length,
      itemBuilder: (ctx, i) {
        final act = widget.activities[i];
        final time = DateFormat('d MMM, HH:mm').format(act.timestamp);
        return ListTile(
          leading: const Icon(Icons.history, color: DriveTheme.textSecondary),
          title: Text(
            act.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text('${act.action} · $time'),
        );
      },
    );
  }

  void _openPreview(BuildContext context, DriveFile file) {
    if (widget.onOpenFile != null) {
      widget.onOpenFile!(file);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FilePreviewScreen(file: file)),
    );
  }

  Future<void> _openActions(BuildContext context, DriveFile file) async {
    final action = await FileActionsSheet.show(context, file);
    if (action != null) widget.onFileAction?.call(file, action);
  }
}
