import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../../core/theme/drive_theme.dart';
import 'file_list_tile.dart';

class FileGridCard extends StatelessWidget {
  final DriveFile file;
  final VoidCallback? onTap;
  final VoidCallback? onMoreTap;

  const FileGridCard({
    super.key,
    required this.file,
    this.onTap,
    this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onMoreTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: DriveTheme.searchPillColor.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DriveFileIcon(type: file.type, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    file.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: DriveTheme.textPrimary,
                    ),
                  ),
                ),
                InkWell(
                  onTap: onMoreTap,
                  child: const Icon(
                    Icons.more_vert,
                    size: 18,
                    color: DriveTheme.textSecondary,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Center(
              child: DriveFileIcon(type: file.type, size: 42),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
