import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../../core/theme/drive_theme.dart';
import '../widgets/file_list_tile.dart';

class FilePreviewScreen extends StatelessWidget {
  final DriveFile file;

  const FilePreviewScreen({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriveTheme.surfaceWhite,
      appBar: AppBar(
        title: Text(
          file.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    final path = file.localPath;
    if (path == null || path.isEmpty || !File(path).existsSync()) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DriveFileIcon(type: file.type, size: 56),
          const SizedBox(height: 16),
          Text(
            file.displayName,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          const Text(
            'Unduh file terlebih dahulu untuk melihat pratinjau lokal',
            style: TextStyle(color: DriveTheme.textSecondary),
          ),
        ],
      );
    }

    if (file.type == DriveFileType.image) {
      return InteractiveViewer(
        child: Image.file(File(path)),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DriveFileIcon(type: file.type, size: 56),
        const SizedBox(height: 16),
        Text('Tersimpan di $path'),
      ],
    );
  }
}
