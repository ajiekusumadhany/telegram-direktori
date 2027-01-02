import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import 'file_list_tile.dart';

enum FileAction {
  open,
  downloadOffline,
  removeOffline,
  saveToGallery,
  saveToDownloads,
  toggleStar,
  share,
  rename,
  move,
  delete,
}

class FileActionsSheet extends StatelessWidget {
  final DriveFile file;
  final void Function(FileAction action) onAction;

  const FileActionsSheet({
    super.key,
    required this.file,
    required this.onAction,
  });

  static Future<FileAction?> show(BuildContext context, DriveFile file) {
    return showModalBottomSheet<FileAction>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => FileActionsSheet(
        file: file,
        onAction: (action) => Navigator.of(ctx).pop(action),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          ListTile(
            leading: DriveFileIcon(type: file.type),
            title: Text(
              file.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.open_in_new),
            title: const Text('Buka / Pratinjau'),
            onTap: () => onAction(FileAction.open),
          ),
          ListTile(
            leading: Icon(
              file.isOfflineAvailable
                  ? Icons.offline_pin
                  : Icons.download_for_offline_outlined,
            ),
            title: Text(
              file.isOfflineAvailable
                  ? 'Hapus dari offline'
                  : 'Unduh untuk offline',
            ),
            onTap: () => onAction(
              file.isOfflineAvailable
                  ? FileAction.removeOffline
                  : FileAction.downloadOffline,
            ),
          ),
          if (file.type == DriveFileType.image ||
              file.type == DriveFileType.video)
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Simpan ke Galeri'),
              onTap: () => onAction(FileAction.saveToGallery),
            ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Simpan ke Unduhan'),
            onTap: () => onAction(FileAction.saveToDownloads),
          ),
          ListTile(
            leading: Icon(file.isStarred ? Icons.star : Icons.star_border),
            title: Text(
              file.isStarred ? 'Hapus dari Berbintang' : 'Tambah ke Berbintang',
            ),
            onTap: () => onAction(FileAction.toggleStar),
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('Bagikan'),
            onTap: () => onAction(FileAction.share),
          ),
          ListTile(
            leading: const Icon(Icons.drive_file_rename_outline),
            title: const Text('Ganti nama'),
            onTap: () => onAction(FileAction.rename),
          ),
          ListTile(
            leading: const Icon(Icons.drive_file_move_outlined),
            title: const Text('Pindahkan ke folder'),
            onTap: () => onAction(FileAction.move),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text('Hapus', style: TextStyle(color: Colors.red)),
            onTap: () => onAction(FileAction.delete),
          ),
          const SizedBox(height: 8),
        ],
        ),
      ),
    );
  }
}
