import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/models/drive_file.dart';
import '../../core/theme/drive_theme.dart';

class DriveFileIcon extends StatelessWidget {
  final DriveFileType type;
  final double size;

  const DriveFileIcon({super.key, required this.type, this.size = 24});

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (type) {
      DriveFileType.doc => (Icons.article, DriveTheme.docsBlue),
      DriveFileType.slide => (Icons.slideshow, DriveTheme.slidesAmber),
      DriveFileType.sheet => (Icons.table_chart, DriveTheme.sheetsGreen),
      DriveFileType.pdf => (Icons.picture_as_pdf, DriveTheme.pdfRed),
      DriveFileType.image => (Icons.image, DriveTheme.mediaPurple),
      DriveFileType.video => (Icons.videocam, DriveTheme.pdfRed),
      DriveFileType.audio => (Icons.audiotrack, DriveTheme.mediaPurple),
      DriveFileType.other => (Icons.insert_drive_file, DriveTheme.folderGray),
    };

    return Container(
      width: size + 8,
      height: size + 8,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white, size: size * 0.72),
    );
  }
}

class FileListTile extends StatelessWidget {
  final DriveFile file;
  final String? subtitleOverride;
  final VoidCallback? onTap;
  final VoidCallback? onMoreTap;
  final VoidCallback? onDelete;

  const FileListTile({
    super.key,
    required this.file,
    this.subtitleOverride,
    this.onTap,
    this.onMoreTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dateText = DateFormat('d MMM yyyy').format(file.createdAt);
    final subtitle = subtitleOverride ?? 'Anda mengupload · $dateText';

    final tile = InkWell(
      onTap: onTap,
      onLongPress: onMoreTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            DriveFileIcon(type: file.type),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: DriveTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (file.isStarred) ...[
                        const Icon(
                          Icons.star,
                          size: 13,
                          color: DriveTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (file.isOfflineAvailable) ...[
                        const Icon(
                          Icons.offline_pin,
                          size: 13,
                          color: DriveTheme.sheetsGreen,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: DriveTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.more_vert,
                color: DriveTheme.textSecondary,
                size: 20,
              ),
              onPressed: onMoreTap,
            ),
          ],
        ),
      ),
    );

    if (onDelete == null) return tile;

    return Dismissible(
      key: ValueKey('file_${file.chatId}_${file.messageId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: DriveTheme.pdfRed,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hapus',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.delete_outline, color: Colors.white),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Hapus file?'),
                content: Text('Hapus "${file.displayName}" dari Telegram?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: DriveTheme.pdfRed,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Hapus'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) => onDelete!(),
      child: tile,
    );
  }
}
