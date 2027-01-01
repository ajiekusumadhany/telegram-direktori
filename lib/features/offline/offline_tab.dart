import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../../core/theme/drive_theme.dart';
import '../preview/file_preview_screen.dart';
import '../widgets/file_list_tile.dart';

class OfflineTab extends StatelessWidget {
  final List<DriveFile> files;
  final void Function(DriveFile file)? onRetry;

  const OfflineTab({
    super.key,
    required this.files,
    this.onRetry,
  });

  const factory OfflineTab.forTest({
    Key? key,
    required List<DriveFile> files,
    void Function(DriveFile file)? onRetry,
  }) = OfflineTab;

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada file offline',
          style: TextStyle(color: DriveTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: files.length,
      itemBuilder: (ctx, i) {
        final f = files[i];
        if (f.transferStatus == TransferStatus.failed) {
          return ListTile(
            leading: DriveFileIcon(type: f.type),
            title: Text(
              f.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: const Text(
              'Transfer gagal',
              style: TextStyle(color: DriveTheme.pdfRed, fontSize: 12),
            ),
            trailing: TextButton(
              onPressed: () => onRetry?.call(f),
              child: const Text('Coba lagi'),
            ),
          );
        }

        if (f.transferStatus == TransferStatus.downloading ||
            f.transferStatus == TransferStatus.uploading ||
            f.transferStatus == TransferStatus.queued) {
          return ListTile(
            leading: DriveFileIcon(type: f.type),
            title: Text(
              f.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: LinearProgressIndicator(
              value: f.transferProgress > 0 ? f.transferProgress : null,
            ),
          );
        }

        return FileListTile(
          file: f,
          subtitleOverride: 'Tersedia offline',
          onTap: () => Navigator.of(ctx).push(
            MaterialPageRoute(builder: (_) => FilePreviewScreen(file: f)),
          ),
        );
      },
    );
  }
}
