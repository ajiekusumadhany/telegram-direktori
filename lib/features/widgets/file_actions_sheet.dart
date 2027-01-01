import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import 'file_list_tile.dart';

enum FileAction { open, downloadOffline, toggleStar, share, rename, delete }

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
            title: const Text('Open / Preview'),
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
                  ? 'Available offline'
                  : 'Download for offline',
            ),
            onTap: () => onAction(FileAction.downloadOffline),
          ),
          ListTile(
            leading: Icon(file.isStarred ? Icons.star : Icons.star_border),
            title: Text(file.isStarred ? 'Remove from Starred' : 'Add to Starred'),
            onTap: () => onAction(FileAction.toggleStar),
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('Share'),
            onTap: () => onAction(FileAction.share),
          ),
          ListTile(
            leading: const Icon(Icons.drive_file_rename_outline),
            title: const Text('Rename'),
            onTap: () => onAction(FileAction.rename),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: const Text('Delete', style: TextStyle(color: Colors.red)),
            onTap: () => onAction(FileAction.delete),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
