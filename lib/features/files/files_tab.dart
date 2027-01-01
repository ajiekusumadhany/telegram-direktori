import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../../core/models/drive_folder.dart';
import '../../core/theme/drive_theme.dart';
import '../preview/file_preview_screen.dart';
import '../widgets/file_actions_sheet.dart';
import '../widgets/file_list_tile.dart';

class FilesTab extends StatefulWidget {
  final List<DriveFolder> folders;
  final List<DriveFile> files;
  final void Function(DriveFile file, FileAction action)? onFileAction;
  final void Function(DriveFile file)? onOpenFile;
  final void Function(int? chatId)? onActiveFolderChanged;

  const FilesTab({
    super.key,
    required this.folders,
    required this.files,
    this.onFileAction,
    this.onOpenFile,
    this.onActiveFolderChanged,
  });

  @override
  State<FilesTab> createState() => _FilesTabState();
}

class _FilesTabState extends State<FilesTab> {
  DriveFolder? _activeFolder;
  final Set<String> _dismissedKeys = {};

  @override
  Widget build(BuildContext context) {
    if (_activeFolder != null) {
      final folderFiles = widget.files
          .where(
            (f) =>
                f.chatId == _activeFolder!.chatId &&
                !_dismissedKeys.contains('${f.chatId}_${f.messageId}'),
          )
          .toList();
      return Column(
        children: [
          ListTile(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                setState(() => _activeFolder = null);
                widget.onActiveFolderChanged?.call(null);
              },
            ),
            title: Text(
              _activeFolder!.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const Divider(),
          Expanded(
            child: folderFiles.isEmpty
                ? const Center(
                    child: Text(
                      'Folder ini masih kosong',
                      style: TextStyle(color: DriveTheme.textSecondary),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 120),
                    itemCount: folderFiles.length,
                    itemBuilder: (ctx, i) {
                      final f = folderFiles[i];
                      return FileListTile(
                        file: f,
                        onTap: () => widget.onOpenFile != null
                            ? widget.onOpenFile!(f)
                            : Navigator.of(ctx).push(
                                MaterialPageRoute(
                                  builder: (_) => FilePreviewScreen(file: f),
                                ),
                              ),
                        onMoreTap: () async {
                          final action = await FileActionsSheet.show(ctx, f);
                          if (action != null) {
                            widget.onFileAction?.call(f, action);
                          }
                        },
                        onDelete: () {
                          setState(
                            () => _dismissedKeys
                                .add('${f.chatId}_${f.messageId}'),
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

    if (widget.folders.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada folder tersinkron.\nPesan Tersimpan & channel pribadi akan tampil di sini.',
          textAlign: TextAlign.center,
          style: TextStyle(color: DriveTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: widget.folders.length,
      itemBuilder: (ctx, i) {
        final folder = widget.folders[i];
        return ListTile(
          leading: Icon(
            folder.isSavedMessages ? Icons.bookmark : Icons.folder,
            color: DriveTheme.folderGray,
            size: 28,
          ),
          title: Text(
            folder.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            folder.isSavedMessages ? 'Folder utama pribadi' : 'Channel pribadi Telegram',
            style: const TextStyle(fontSize: 12, color: DriveTheme.textSecondary),
          ),
          onTap: () {
            setState(() => _activeFolder = folder);
            widget.onActiveFolderChanged?.call(folder.chatId);
          },
        );
      },
    );
  }
}
